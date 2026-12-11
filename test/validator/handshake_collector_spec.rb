require_relative '../../lib/rsmp/validator'

describe RSMP::Validator::HandshakeCollector do
  let(:proxy) do
    Object.new.extend(RSMP::Distributor).tap do |object|
      object.initialize_distributor
      object.define_singleton_method(:log) { |*, **| nil }
    end
  end

  def capture(version, site_direction = :out, expect_aggregate: true)
    subject.new(proxy, version: version, site_direction: site_direction, expect_aggregate: expect_aggregate,
                       timeout: 5).start
  end

  def send_message(type, direction, attributes = {})
    message = type.new(attributes).tap { |item| item.direction = direction }
    proxy.distribute(message)
    message
  end

  def reply(message, type = RSMP::MessageAck)
    direction = message.direction == :out ? :in : :out
    send_message(type, direction, 'oMId' => message.m_id)
  end

  def exchange(site_direction = :out)
    other = site_direction == :in ? :out : :in
    [RSMP::Version, RSMP::Watchdog].each do |type|
      reply(send_message(type, site_direction))
      reply(send_message(type, other))
    end
  end

  it 'allows a legacy alarm after the aggregate and waits for the matching incoming ACK' do
    collector = capture('3.2.2')
    exchange
    aggregate = send_message(RSMP::AggregatedStatus, :out)
    reply(send_message(RSMP::AlarmIssue, :out))
    send_message(RSMP::MessageAck, :out, 'oMId' => aggregate.m_id)
    expect(collector.active?).to be == true
    reply(aggregate)
    expect(collector.active?).to be == false
    expect(collector.sequence_error).to be_nil
  end

  it 'reports a legacy alarm before the aggregate' do
    collector = capture('3.2.2')
    exchange
    send_message(RSMP::AlarmIssue, :out)
    reply(send_message(RSMP::AggregatedStatus, :out))
    expect(collector.sequence_error).to be(:include?, 'alarm before')
  end

  it 'requires a positive legacy aggregate acknowledgement' do
    collector = capture('3.2.2')
    exchange
    reply(send_message(RSMP::AggregatedStatus, :out), RSMP::MessageNotAck)
    expect(collector.sequence_error).to be(:include?, 'rejected')
  end

  [RSMP::MessageAck, RSMP::MessageNotAck].each do |response|
    it "completes Core 3.3.0 on the aggregate's #{response}" do
      collector = capture('3.3.0', :in)
      exchange(:in)
      reply(send_message(RSMP::ComponentList, :in))
      aggregate = send_message(RSMP::AggregatedStatus, :in)
      send_message(response, :out, 'oMId' => RSMP::Message.make_m_id)
      expect(collector.active?).to be == true
      reply(aggregate, response)
      expect(collector.active?).to be == false
      send_message(RSMP::AlarmIssue, :in)
      expect(collector.sequence_error).to be_nil
    end
  end

  it 'reports a site alarm before the Core 3.3.0 aggregate reply' do
    collector = capture('3.3.0', :in)
    exchange(:in)
    reply(send_message(RSMP::ComponentList, :in))
    aggregate = send_message(RSMP::AggregatedStatus, :in)
    send_message(RSMP::AlarmIssue, :in)
    reply(aggregate)
    expect(collector.sequence_error).to be(:include?, 'Alarm')
  end

  it 'requires the ComponentList before the Core 3.3.0 aggregate' do
    collector = capture('3.3.0')
    exchange
    reply(send_message(RSMP::AggregatedStatus, :out))
    expect(collector.sequence_error).to be(:include?, 'ComponentList')
  end

  it 'rejects a watchdog exchange when its ACK references another message' do
    collector = capture('3.2.2')
    reply(send_message(RSMP::Version, :out))
    reply(send_message(RSMP::Version, :in))
    watchdog = send_message(RSMP::Watchdog, :out)
    send_message(RSMP::MessageAck, :in, 'oMId' => RSMP::Message.make_m_id)
    reply(send_message(RSMP::Watchdog, :in))
    reply(send_message(RSMP::AggregatedStatus, :out))
    expect(collector.sequence_error).to be(:include?, watchdog.m_id)
  end

  it 'allows either Version sender first on Core 3.1.2 and can finish without an SXL aggregate' do
    collector = capture('3.1.2', expect_aggregate: false)
    exchange(:in)
    expect(collector.active?).to be == false
    expect(collector.sequence_error).to be_nil
  end
end
