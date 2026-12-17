module RSMP
  module Validator
    # Helper class for testing RSMP sites.
    # Runs a local RSMP supervisor inside an Async reactor.
    # Only one site is expected to connect to the supervisor.
    class SiteTester < RSMP::Validator::Tester
      class << self
        attr_accessor :instance

        def connected(options = {}, &)
          instance.connected(options, &)
        end

        def reconnected(options = {}, &)
          instance.reconnected(options, &)
        end

        def disconnected(&)
          instance.disconnected(&)
        end

        def isolated(options = {}, &)
          instance.isolated(options, &)
        end

        def stop
          instance.stop
        end
      end

      def parse_config
        setup_supervisor_config
      end

      def setup_supervisor_config
        @supervisor_config = config['local_supervisor']
        raise "config 'local_supervisor' is missing" unless @supervisor_config

        @supervisor_config['max_sites'] ||= 1
        @supervisor_config['sites'] ||= {}
        @supervisor_config['sites']['default'] ||= {}
        apply_security_codes
      end

      def apply_security_codes
        return unless config['secrets'].is_a?(Hash)

        security_codes = config.dig('secrets', 'security_codes')
        return unless security_codes.is_a?(Hash) && !@supervisor_config['sites']['default']['security_codes']

        @supervisor_config['sites']['default']['security_codes'] = security_codes
      end

      def build_node(options)
        logger = create_supervisor_logger(@supervisor_config)
        supervisor_settings = ConfigNormalizer.normalize_supervisor_settings(
          @supervisor_config.deep_merge(rsmp_node_options(options))
        )

        RSMP::Supervisor.new(
          supervisor_settings: supervisor_settings,
          logger: logger,
          traffic_observer: @traffic,
          collect: options['collect']
        )
      end

      def wait_for_connection
        @proxy = @node.proxies.first
        return if @proxy

        log 'Waiting for site to connect'
        result = @node.wait_for_site(:any, timeout: config['timeouts']['connect'])
        raise RSMP::ConnectionError, "Site did not connect within #{config['timeouts']['connect']}s" if result.failure?

        @proxy = result.value
      end

      def wait_for_handshake
        return if @proxy.ready?

        log 'Waiting for site to become ready'
        result = @proxy.wait_for_state :ready, timeout: config['timeouts']['ready']
        raise RSMP::ConnectionError, result.failure.message if result.failure?

        log 'Ready'
      end

      def create_supervisor_logger(supervisor_config)
        log_settings = supervisor_config.is_a?(Hash) ? supervisor_config['log'] : nil
        logger_settings = RSMP::Validator.node_log_settings.merge('prefix' => '[SUPERVISOR]')
        return RSMP::Logger.new(logger_settings) unless log_settings && !log_settings.empty?

        logger_settings.merge!(log_settings)
        logger_settings.delete('stream') if log_settings['path']
        RSMP::Logger.new(logger_settings)
      end

      def rsmp_node_options(options)
        options.except('collect')
      end

      private

      def wait_for_proxy
        super
        return if @initial_unsubscribe_done || config.fetch('sxls').empty?

        @proxy.unsubscribe_from_all(component: RSMP::Validator.get_config('main_component')).value!
        @initial_unsubscribe_done = true
      end

      # The rejection lists our supported versions. The request has the site's offer.
      def site_sxl_offer
        request = @proxy.archive.items.reverse_each.find do |item|
          item[:direction] == :in && item[:message].is_a?(RSMP::Version) && item[:message].request?
        end
        request[:message].sxls if request
      end

      def peer_sxl_details(missing)
        offered = site_sxl_offer
        return unless offered

        if missing.one? && offered.one? && missing.first['name'] == offered.first['name']
          "site offered #{offered.first['version']}"
        else
          "site offered #{describe_sxls(offered)}"
        end
      end
    end
  end
end
