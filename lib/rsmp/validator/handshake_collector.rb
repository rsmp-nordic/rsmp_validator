module RSMP
  module Validator
    # Captures both directions from connection start through the initial aggregate's reply.
    class HandshakeCollector < RSMP::Collector
      def initialize(proxy, version:, site_direction:, expect_aggregate:, timeout:)
        @version = version
        @site_direction = site_direction
        @expect_aggregate = expect_aggregate
        super(proxy, timeout: timeout, title: 'Connection sequence')
      end

      def reset
        @aggregate = nil
        super
      end

      def keep(message)
        @aggregate ||= message if from_site?(message) && message.type == 'AggregatedStatus'
        super
      end

      def done?
        return watchdogs_acknowledged? unless @expect_aggregate

        @aggregate && reply_to?(messages.last, @aggregate)
      end

      def describe_progress
        return 'Waiting for both Watchdog acknowledgements' unless @expect_aggregate

        return 'Waiting for initial AggregatedStatus' unless @aggregate

        "Waiting for reply to initial AggregatedStatus #{@aggregate.m_id}"
      end

      def sequence_error
        reports = messages.reject { |message| acknowledgement?(message) }
        opening_error(reports.take(4)) || startup_error(reports.drop(4)) || acknowledgement_error(reports)
      end

      private

      def opening_error(opening)
        types = opening.map(&:type)
        expected = %w[Version Version Watchdog Watchdog]
        return "Expected #{expected}, got #{types}" unless types == expected

        return 'Watchdog arrived before the Version exchange finished' unless versions_acknowledged?(opening.take(2))

        pair = opening.each_slice(2).find { |exchange| !valid_sender_order?(exchange) }
        "Unexpected sender order for #{pair.first.type}" if pair
      end

      def versions_acknowledged?(versions)
        phase = messages.take_while { |message| message.type != 'Watchdog' }
        versions.all? { |message| acknowledged?(message, phase) }
      end

      def valid_sender_order?(exchange)
        senders = exchange.map { |message| from_site?(message) }
        early_version? ? senders.uniq.size == 2 : senders == [true, false]
      end

      def startup_error(reports)
        return unless @expect_aggregate

        @version == '3.3.0' ? modern_startup_error(reports) : legacy_startup_error(reports)
      end

      def legacy_startup_error(reports)
        before_aggregate = reports.take_while { |message| !message.equal?(@aggregate) }
        if before_aggregate.any? { |message| from_site?(message) && message.type == 'Alarm' }
          return 'Site sent an alarm before its initial AggregatedStatus'
        end

        'Initial AggregatedStatus was rejected' if messages.last.type == 'MessageNotAck'
      end

      def modern_startup_error(reports)
        startup = reports.reject { |message| message.type == 'Watchdog' }
        types = startup.map(&:type)
        return if types == %w[ComponentList AggregatedStatus] && startup.all? { |message| from_site?(message) }

        "Expected site ComponentList then AggregatedStatus before its acknowledgement, got #{types}"
      end

      def acknowledgement_error(reports)
        required = reports.take(4)
        required += reports.select { |message| message.type == 'ComponentList' } if @version == '3.3.0'
        missing = required.find { |report| !acknowledged?(report) }
        "Missing MessageAck for #{missing.type} #{missing.m_id}" if missing
      end

      def from_site?(message)
        message.direction == @site_direction
      end

      def early_version?
        %w[3.1.1 3.1.2 3.1.3].include?(@version)
      end

      def acknowledgement?(message)
        %w[MessageAck MessageNotAck].include?(message.type)
      end

      def reply_to?(message, original)
        message.direction != original.direction && acknowledgement?(message) &&
          message.attributes['oMId'] == original.m_id
      end

      def watchdogs_acknowledged?
        watchdogs = messages.select { |message| message.type == 'Watchdog' }.uniq(&:direction)
        watchdogs.size == 2 && watchdogs.all? { |message| acknowledged?(message) }
      end

      def acknowledged?(original, trace = messages)
        trace.drop_while { |message| !message.equal?(original) }.any? do |message|
          message.type == 'MessageAck' && reply_to?(message, original)
        end
      end
    end
  end
end
