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
      'timeouts' => { 'ready' => 1 }, 'sxls' => [tlc]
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
