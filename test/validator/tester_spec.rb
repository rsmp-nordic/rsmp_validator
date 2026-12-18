require_relative '../../lib/rsmp/validator'

describe RSMP::Validator::Tester do
  let(:tlc) { { 'name' => 'tlc', 'version' => '1.2.1' } }
  let(:proxy) do
    Struct.new(:accepted_sxls, :rejected_sxls, :archive, :unsubscribed, :ready) do
      def core_3_3_0_or_newer? = true
      def ready? = ready

      def wait_for_state(state, **)
        self.ready = state == :ready
        RSMP::Result.success(self)
      end

      def unsubscribe_from_all(component:)
        unsubscribed << component
        RSMP::Result.success(self)
      end
    end.new([], [], RSMP::Archive.new, [], false)
  end

  before do
    @old_config = RSMP::Validator.config
    RSMP::Validator.config = {
      'local_supervisor' => {}, 'local_site' => {}, 'main_component' => 'TC',
      'timeouts' => { 'connect' => 2, 'ready' => 1 }, 'sxls' => [tlc]
    }
  end

  after do
    RSMP::Validator.config = @old_config
  end

  def tester(klass = RSMP::Validator::SiteTester)
    peer = proxy
    klass.new.tap do |instance|
      instance.define_singleton_method(:wait_for_connection) { @proxy = peer }
      instance.define_singleton_method(:log) { |*| nil }
    end
  end

  def site_tester(&wait)
    node = Object.new
    node.define_singleton_method(:wait_for_site, &wait)
    RSMP::Validator::SiteTester.new.tap do |site|
      site.instance_variable_set(:@node, node)
      site.define_singleton_method(:log) { |*| nil }
    end
  end

  def rejection(reason, type: :connection_ended)
    failure = RSMP::Failure.new(code: :protocol_failure, message: reason, source: :peer)
    RSMP::Event.new(type: type, source: proxy, failure: failure)
  end

  it 'reports a local listener failure without waiting for a site' do
    error = Errno::EADDRINUSE.new
    message = 'Cannot start supervisor on 127.0.0.1:12111. Address already in use.'
    startup = RSMP::Result.failure(:listen_failed, message: message, cause: error)
    node = RSMP::Supervisor.new(log_settings: { 'active' => false })
    node.define_singleton_method(:start) { |parent:| parent.async { startup } }
    node.define_singleton_method(:wait_for_startup) { |**| startup }
    site = RSMP::Validator::SiteTester.new
    site.define_singleton_method(:build_node) { |_| node }

    Sync do
      expect { site.connected { raise 'Unexpected connection' } }.to raise_exception(
        RSMP::ConnectionError, message: be == message
      )
    end
  end

  it 'returns the auto supervisor task after startup and stops a timed-out listener' do
    auto = RSMP::Validator::AutoSupervisor.new
    auto.define_singleton_method(:log) { |*| nil }
    node = Object.new
    node.define_singleton_method(:start) { |parent:| @task = parent.async(&:sleep) }
    node.define_singleton_method(:stop) { @task.cancel }
    node.define_singleton_method(:task) { @task }
    results = [RSMP::Result.failure(:timeout), RSMP::Result.success]
    node.define_singleton_method(:wait_for_startup) { |**| results.shift }
    auto.define_singleton_method(:build_node) { node }

    Sync do
      expect { auto.start }.to raise_exception(RSMP::ConnectionError)
      expect(node.task).to be(:cancelled?)
      expect(auto.start).to be(:equal?, node.task)
    ensure
      auto.stop
    end
  end

  it 'reports the latest rejection when the site keeps retrying' do
    first = rejection('Unknown site', type: :connection_rejected)
    last = rejection('Rejected Version: unsupported SXL')
    site = site_tester do |*|
      site.receive_event(first)
      site.receive_event(last)
      RSMP::Result.failure(:timeout)
    end

    expect { site.wait_for_connection }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Handshake failed. Rejected Version: unsupported SXL'
    )
  end

  it 'forgets a rejected attempt after a successful retry' do
    rejected = rejection('Rejected Version')
    results = [RSMP::Result.success(proxy), RSMP::Result.failure(:timeout)]
    site = site_tester do |*|
      site.receive_event(rejected) if results.size == 2
      results.shift
    end

    expect(site.wait_for_connection).to be == proxy
    expect { site.wait_for_connection }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Site did not connect within 2s.'
    )
  end

  it 'distinguishes an incomplete handshake from a missing connection' do
    proxy.define_singleton_method(:wait_for_state) { |*, **| RSMP::Result.failure(:timeout) }

    expect { tester.send(:wait_for_proxy) }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Site connected, but handshake did not complete within 1s.'
    )
  end

  it 'reports a connection rejected before a proxy exists' do
    rejected = rejection('Unknown site', type: :connection_rejected)
    site = site_tester do |*|
      site.receive_event(rejected)
      RSMP::Result.failure(:timeout)
    end

    expect { site.wait_for_connection }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Connection failed. Unknown site'
    )
  end

  it 'reports a supervisor rejecting the Version request while waiting for ready' do
    supervisor = tester(RSMP::Validator::SupervisorTester)
    event = rejection('Connection ended').with(context: { reason: :version_rejected })
    proxy.define_singleton_method(:wait_for_state) do |*, **|
      supervisor.receive_event(event)
      RSMP::Result.failure(:timeout)
    end

    expect { supervisor.send(:wait_for_proxy) }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Handshake failed. Supervisor rejected the Version request.'
    )
  end

  it 'reports the site offer before attempting to unsubscribe' do
    offer = tlc.merge('version' => '1.2.0')
    request = RSMP::Version.new({ 'step' => 'Request', 'SXLS' => [offer] }, :in)
    proxy.archive.add(RSMP::Archive.prepare_item(message: request))
    proxy.rejected_sxls << { 'name' => 'tlc', 'status' => 'mismatch', 'supported' => ['1.2.1'] }

    expect { tester.send(:wait_for_proxy) }.to raise_exception(
      RSMP::ConnectionError,
      message: be == 'Expected sxl tlc 1.2.1 but site offered 1.2.0.'
    )
    expect(proxy.unsubscribed).to be == []
  end

  it 'checks every required SXL even when the proxy is already ready' do
    proxy.ready = true
    other = { 'name' => 'other', 'version' => '1.0.0' }
    RSMP::Validator.config['sxls'] << other
    proxy.accepted_sxls << other

    expect { tester.send(:wait_for_proxy) }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Expected sxl tlc 1.2.1. Accepted other 1.0.0.'
    )
    expect(proxy.unsubscribed).to be == []
  end

  it 'clears subscriptions once and still checks the version on subsequent connections' do
    site = tester
    proxy.accepted_sxls << tlc.merge('status' => 'ok')
    2.times { site.send(:wait_for_proxy) }
    proxy.accepted_sxls.replace([tlc.merge('version' => '1.3.0')])

    expect { site.send(:wait_for_proxy) }.to raise_exception(RSMP::ConnectionError)
    expect(proxy.unsubscribed).to be == ['TC']
  end

  it 'allows a Core-only connection without clearing subscriptions' do
    RSMP::Validator.config['sxls'] = []
    tester.send(:wait_for_proxy)
    expect(proxy.unsubscribed).to be == []
  end

  it 'reports the versions supported by a rejecting supervisor' do
    proxy.rejected_sxls << { 'name' => 'tlc', 'status' => 'mismatch', 'supported' => ['1.3.0'] }
    supervisor = tester(RSMP::Validator::SupervisorTester)

    expect { supervisor.send(:wait_for_proxy) }.to raise_exception(
      RSMP::ConnectionError, message: be == 'Expected sxl tlc 1.2.1 but supervisor rejected tlc (supports 1.3.0).'
    )
  end
end
