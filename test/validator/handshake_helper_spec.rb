require_relative '../../lib/rsmp/validator'

describe RSMP::Validator::Helpers::Handshake do
  let(:filter) { subject.supervisor_sequence_filter }
  let(:status) { RSMP::AggregatedStatus.new({}, :out) }
  let(:alarm) { RSMP::AlarmIssue.new({}, :out) }

  def reply(message, type = RSMP::MessageAck)
    type.build_from(message).tap { |ack| ack.direction = :in }
  end

  it 'keeps the handshake and waits for the initial status acknowledgement across alarm traffic' do
    watchdog = RSMP::Watchdog.new({}, :out)
    ack = reply(status)
    messages = [watchdog, status, alarm, reply(alarm), ack]
    expect(messages.select(&filter)).to be == [watchdog, status, ack]
  end

  it 'keeps an alarm sent before the initial status visible to the sequence check' do
    expect(filter.call(alarm)).to be == true
  end

  it 'ignores outgoing acknowledgements and replies to subsequent status messages' do
    other = RSMP::AggregatedStatus.new({}, :out)
    outgoing = RSMP::MessageAck.new({ 'oMId' => status.m_id }, :out)
    messages = [status, outgoing, other, reply(other)]
    expect(messages.select(&filter)).to be == [status]
  end

  it 'keeps a rejection of the initial status so the sequence check fails immediately' do
    rejection = reply(status, RSMP::MessageNotAck)
    expect([status, rejection].select(&filter)).to be == [status, rejection]
  end
end
