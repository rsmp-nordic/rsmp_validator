require_relative '../handshake_collector'

module RSMP
  module Validator
    module Helpers
      # Checks the connection trace from either end of the connection.
      module Handshake
        def check_sequence(version)
          if RSMP::Validator.mode == :site
            settings = { 'sites' => { 'default' => { 'core_version' => version } } }
            with_site(:isolated, **settings, 'collect' => handshake_capture(version, :in)) do |proxy|
              verify_handshake(proxy)
            end
          else
            with_supervisor(:isolated, 'core_version' => version,
                                       'collect' => handshake_capture(version, :out)) do |proxy|
              verify_handshake(proxy)
            end
          end
        end

        def handshake_capture(version, site_direction)
          timeout = RSMP::Validator.get_config('timeouts', 'ready')
          expect_aggregate = version == '3.3.0' || !VersionFilter.configured_sxl('tlc').nil?
          lambda do |proxy|
            HandshakeCollector.new(proxy, version: version, site_direction: site_direction,
                                          expect_aggregate: expect_aggregate, timeout: timeout)
          end
        end

        def verify_handshake(proxy)
          proxy.collector.wait!
          assert(proxy.ready?, 'Expected the connection to be ready')
          error = proxy.collector.sequence_error
          assert(error.nil?, error || 'Completed the connection sequence')
        end
      end
    end
  end
end
