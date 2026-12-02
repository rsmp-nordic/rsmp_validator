# frozen_string_literal: true

module RSMP
  module Validator
    module Compliance
      # Accumulates plain RSMP frames observed on the tester side of a run.
      class Traffic
        def initialize
          @totals = %i[received sent].to_h do |direction|
            [direction, { 'messages' => 0, 'bytes' => 0, 'by_type' => {} }]
          end
        end

        def observe(direction, type, payload_bytes, frame_bytes)
          totals = @totals.fetch(direction)
          totals['bytes'] += frame_bytes
          return unless type

          totals['messages'] += 1
          stats = totals['by_type'][type] ||= {
            'count' => 0, 'payload_bytes' => 0,
            'min_payload_bytes' => payload_bytes, 'max_payload_bytes' => payload_bytes
          }
          stats['count'] += 1
          stats['payload_bytes'] += payload_bytes
          stats['min_payload_bytes'] = payload_bytes if payload_bytes < stats['min_payload_bytes']
          stats['max_payload_bytes'] = payload_bytes if payload_bytes > stats['max_payload_bytes']
        end

        def to_h
          @totals.transform_keys(&:to_s)
        end
      end
    end
  end
end
