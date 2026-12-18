module RSMP
  module Validator
    # Suite lifecycle: startup and shutdown of the Async reactor and auto nodes.
    module Lifecycle
      # Initialize the validator system at sus startup.
      def setup(sus_config)
        @verbose = sus_config.verbose?
        @log_stream = determine_log_stream(sus_config)
        determine_mode sus_config
        initialize_logging log_settings: {} # minimal init so log() works during config loading
        load_tester_config
        load_auto_node_config
        setup_logging # reinitialize with config-specific settings
        build_auto_node
        traffic = sus_config.traffic if sus_config.respond_to?(:traffic)
        build_tester(traffic)
      end

      # Determine the log stream based on sus config.
      def determine_log_stream(sus_config)
        if sus_config.respond_to?(:log_file_io) && sus_config.log_file_io
          sus_config.log_file_io
        elsif sus_config.respond_to?(:log_path) && sus_config.log_path
          File.open(sus_config.log_path, 'w')
        elsif sus_config.respond_to?(:log_to_stdout) && sus_config.log_to_stdout
          $stdout
        else
          File.open(File::NULL, 'w')
        end
      end

      # Set up logging with configuration-specific settings.
      def setup_logging
        settings = load_log_defaults('validator_log').merge('stream' => @log_stream)
        settings = settings.deep_merge(config_log_settings) if config_log_settings
        settings = settings.deep_merge(config['log']) if config.is_a?(Hash) && config['log']
        initialize_logging log_settings: settings

        self.node_log_settings = load_log_defaults('simulator/node_log').merge('stream' => @log_stream)
      end

      def start_node(node)
        task = node.start(parent: Async::Task.current)
        wait_for_startup(node) if node.respond_to?(:wait_for_startup)
        task
      end

      # Called at sus startup: initializes the Async reactor and checks connectivity.
      def before_suite
        setup_reactor
        error = run_startup_checks
        raise error if error
      rescue RSMP::ConnectionError => e
        abort_startup(e, e.message)
      rescue StandardError => e
        abort_startup(e, e.inspect)
      end

      # Called at sus shutdown: stops the auto node and reactor.
      def after_suite
        return unless reactor

        task = reactor.run do |_task|
          begin
            auto_node&.stop
          ensure
            current_tester&.stop
          end
        ensure
          reactor.interrupt
        end
        task.wait
        # Explicitly close the reactor now, while the log stream is still open.
        # Without this, Ruby's fiber scheduler hook fires after the File.open block
        # has closed the log file, causing IOError when cancelled tasks try to log.
        reactor.close
      end

      # Initialize the Async reactor.
      def setup_reactor
        @reactor = Async::Reactor.new
        reactor.annotate 'reactor'
      end

      private

      def wait_for_startup(node)
        result = node.wait_for_startup(timeout: config.dig('timeouts', 'connect'))
        return if result.success?

        raise RSMP::ConnectionError, result.failure.message, cause: result.failure.cause
      ensure
        node.stop unless result&.success?
      end

      def current_tester
        mode == :site ? SiteTester.instance : SupervisorTester.instance
      end

      def load_log_defaults(name)
        path = File.expand_path("../../../config/#{name}.yaml", __dir__)
        YAML.load_file(path)
      end

      def run_startup_checks
        error = nil
        reactor.run do |_task|
          auto_node&.start
          check_connection
        rescue StandardError => e
          error = e
        ensure
          reactor.interrupt
        end
        error
      end

      def abort_startup(exception, message)
        warn "Aborting: #{message}".colorize(:red)
        raise exception
      end
    end
  end
end
