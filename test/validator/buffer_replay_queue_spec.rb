require_relative '../../lib/rsmp/validator/buffer_replay_queue'

describe RSMP::Validator::BufferReplayQueue do
  def status_update(component, direction)
    RSMP::StatusUpdate.new('cId' => component).tap { |message| message.direction = direction }
  end

  it 'accepts the incoming Watchdog and queues only incoming updates for the selected component' do
    queue = subject.new(nil, component: 'TC')
    watchdog = RSMP::Watchdog.new('wTs' => '2026-01-01T00:00:00.000Z')
    watchdog.direction = :in
    expect(queue.accept_message?(watchdog)).to be == true
    queue.receive(watchdog)

    expected = status_update('TC', :in)
    queue.receive(status_update('TC', :out))
    queue.receive(status_update('DL1', :in))
    queue.receive(expected)
    expect(queue.messages).to be == [expected]
  end
end
