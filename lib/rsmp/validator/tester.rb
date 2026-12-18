require 'rsmp'
require 'colorize'

module RSMP
  module Validator
    # Base class for testing either a site or a supervisor.
    # Handles running the corresponding local site/supervisor inside an Async reactor.
    class Tester
      include RSMP::Validator::Log

      def config
        RSMP::Validator.config
      end

      # Ensures that the site is connected.
      # If the site is already connected, the block will be called immediately.
      # Otherwise waits until the site is connected before calling the block.
      def connected(options = {})
        start options
        wait_for_proxy
        result = yield Async::Task.current, @node, @proxy
        @node_task.wait if @node_task&.failed?
        result
      end

      # Disconnects the site if connected, then waits until the site is connected
      # before calling the block.
      def reconnected(options = {}, &)
        stop 'Reconnecting'
        connected(options, &)
      end

      # Like connected, except that the connection is closed after the test.
      def isolated(options = {})
        stop 'Isolating'
        start options
        wait_for_proxy
        yield Async::Task.current, @node, @proxy
      ensure
        stop 'Isolating'
      end

      # Disconnects the site if connected before calling the block.
      def disconnected
        stop 'Disconnecting'
        yield Async::Task.current
      end

      # Stop the rsmp supervisor
      def stop(why = nil)
        log why if why && @node
        @node&.stop
        @node_task&.wait
        @node_task = nil
        @node = nil
        @proxy = nil
      end

      def receive_event(event)
        failure = event.failure
        record_connection_failure(event) if @connection_error && failure
        detail = failure ? "#{failure.code}: #{failure.message}" : event.type
        log "Node event: #{detail}", level: :debug
      end

      private

      def wait_for_peer(timeout_message)
        @connection_error = timeout_message
        result = yield
        raise RSMP::ConnectionError, @connection_error if result.failure?

        result.value
      ensure
        @connection_error = nil
      end

      def record_connection_failure(event)
        case event.type
        when :connection_rejected, :connection_attempt_failed
          @connection_error = "Connection failed. #{event.failure.message}"
        when :connection_ended
          @connection_error = case event.context[:reason]
                              when :version_rejected then 'Handshake failed. Supervisor rejected the Version request.'
                              when :peer_closed then 'Peer closed the connection during the handshake.'
                              else "Handshake failed. #{event.failure.message}"
                              end
        end
      end

      def initialize(traffic = nil)
        @traffic = traffic
        parse_config
      end

      # Start the tester node under the shared reactor's current task.
      def start(options = {})
        return if @node

        node = build_node(options)
        node.add_event_receiver(self)
        @node_task = RSMP::Validator.start_node(node)
        @node = node
      end

      # Wait until communication has been established, and handshake completed.
      def wait_for_proxy
        wait_for_connection
        wait_for_handshake
        verify_sxls
      end

      # Core 3.3 can complete the handshake even if some or all SXLS were rejected.
      # Earlier versions require a matching SXL before the proxy becomes ready.
      def verify_sxls
        return unless @proxy.core_3_3_0_or_newer?

        accepted = @proxy.accepted_sxls
        missing = config.fetch('sxls').reject do |expected|
          accepted.any? { |sxl| sxl.slice('name', 'version') == expected.slice('name', 'version') }
        end
        return if missing.empty?

        raise RSMP::ConnectionError, sxl_negotiation_error(missing, accepted)
      end

      def sxl_negotiation_error(missing, accepted)
        message = "Expected sxl #{describe_sxls(missing)}"
        details = peer_sxl_details(missing)
        message << " but #{details}" if details
        message << ". Accepted #{describe_sxls(accepted)}" unless accepted.empty?
        "#{message}."
      end

      def describe_sxls(sxls)
        return 'none' if sxls.empty?

        sxls.map { |sxl| "#{sxl['name']} #{sxl['version']}" }.join(', ')
      end

      def parse_config; end
    end
  end
end
