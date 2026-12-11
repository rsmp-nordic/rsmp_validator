describe 'Site::Core' do
  describe 'Connection Sequence' do
    include RSMP::Validator::Helpers::Handshake

    # Verify the connection sequence when using rsmp core 3.1.1
    #
    # 1. Given the site is connected and using core 3.1.1
    # 2. When handshake messages are sent and received
    # 3. Then the handshake messages should be in the specified sequence corresponding to version 3.1.1
    # 4. And the connection sequence should be complete
    it 'is correct for rsmp version 3.1.1' do
      skip 'requires core == 3.1.1' unless RSMP::Validator.core_matches?('3.1.1')
      check_sequence '3.1.1'
    end

    # Verify the connection sequence when using rsmp core 3.1.2
    #
    # 1. Given the site is connected and using core 3.1.2
    # 2. When handshake messages are sent and received
    # 3. Then the handshake messages should be in the specified sequence corresponding to version 3.1.2
    # 4. And the connection sequence should be complete
    it 'is correct for rsmp version 3.1.2' do
      skip 'requires core == 3.1.2' unless RSMP::Validator.core_matches?('3.1.2')
      check_sequence '3.1.2'
    end

    # Verify the connection sequence when using rsmp core 3.1.3
    #
    # 1. Given the site is connected and using core 3.1.3
    # 2. When handshake messages are sent and received
    # 3. Then the handshake messages should be in the specified sequence corresponding to version 3.1.3
    # 4. And the connection sequence should be complete
    it 'is correct for rsmp version 3.1.3' do
      skip 'requires core == 3.1.3' unless RSMP::Validator.core_matches?('3.1.3')
      check_sequence '3.1.3'
    end

    # Verify the connection sequence when using rsmp core 3.1.4
    #
    # 1. Given the site is connected and using core 3.1.4
    # 2. When handshake messages are sent and received
    # 3. Then the handshake messages should be in the specified sequence corresponding to version 3.1.4
    # 4. And the connection sequence should be complete
    it 'is correct for rsmp version 3.1.4' do
      skip 'requires core == 3.1.4' unless RSMP::Validator.core_matches?('3.1.4')
      check_sequence '3.1.4'
    end

    # Verify the connection sequence when using rsmp core 3.1.5
    #
    # 1. Given the site is connected and using core 3.1.5
    # 2. When handshake messages are sent and received
    # 3. Then the handshake messages should be in the specified sequence corresponding to version 3.1.5
    # 4. And the connection sequence should be complete
    it 'is correct for rsmp version 3.1.5' do
      skip 'requires core == 3.1.5' unless RSMP::Validator.core_matches?('3.1.5')
      check_sequence '3.1.5'
    end

    # Verify the connection sequence when using rsmp core 3.2.0
    #
    # 1. Given the site is connected and using core 3.2.0
    # 2. When handshake messages are sent and received
    # 3. Then the site sends its initial aggregate before startup alarms when the SXL defines one
    # 4. And the supervisor acknowledges that aggregate, even if an alarm arrives in between
    it 'is correct for rsmp version 3.2.0' do
      skip 'requires core == 3.2.0' unless RSMP::Validator.core_matches?('3.2.0')
      check_sequence '3.2.0'
    end

    # Verify the connection sequence when using rsmp core 3.2.1
    #
    # 1. Given the site is connected and using core 3.2.1
    # 2. When handshake messages are sent and received
    # 3. Then the site sends its initial aggregate before startup alarms when the SXL defines one
    # 4. And the supervisor acknowledges that aggregate, even if an alarm arrives in between
    it 'is correct for rsmp version 3.2.1' do
      skip 'requires core == 3.2.1' unless RSMP::Validator.core_matches?('3.2.1')
      check_sequence '3.2.1'
    end

    # Verify the connection sequence when using rsmp core 3.2.2
    #
    # 1. Given the site is connected and using core 3.2.2
    # 2. When handshake messages are sent and received
    # 3. Then the site sends its initial aggregate before startup alarms when the SXL defines one
    # 4. And the supervisor acknowledges that aggregate, even if an alarm arrives in between
    it 'is correct for rsmp version 3.2.2' do
      skip 'requires core == 3.2.2' unless RSMP::Validator.core_matches?('3.2.2')
      check_sequence '3.2.2'
    end

    # Verify the connection sequence when using rsmp core 3.3.0
    #
    # 1. Given the site is connected and using core 3.3.0
    # 2. When handshake messages are sent and received
    # 3. Then the site sends ComponentList followed by its site-wide AggregatedStatus
    # 4. And application traffic waits for the matching aggregate acknowledgement
    it 'is correct for rsmp version 3.3.0' do
      skip 'requires core == 3.3.0' unless RSMP::Validator.core_matches?('3.3.0')
      check_sequence '3.3.0'
    end
  end
end
