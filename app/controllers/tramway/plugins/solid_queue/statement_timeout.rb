# frozen_string_literal: true

module Tramway
  module Plugins
    module SolidQueue
      # Caps the time a dashboard page may spend in the database (PostgreSQL `SET LOCAL statement_timeout`),
      # so huge Solid Queue tables produce a readable "narrow your filter" page instead of a gateway timeout.
      # Configure with ENV['TRAMWAY_SOLID_QUEUE_STATEMENT_TIMEOUT_MS'] (default 5000). Other adapters are not capped.
      module StatementTimeout
        extend ActiveSupport::Concern

        DEFAULT_TIMEOUT_MS = 5_000

        included do
          around_action :with_statement_timeout
        end

        private

        def with_statement_timeout(&)
          return yield unless request.get? && statement_timeout_supported?

          ::SolidQueue::Record.transaction do
            ::SolidQueue::Record.connection.execute("SET LOCAL statement_timeout = #{statement_timeout_ms}")
            yield
          end
        rescue ActiveRecord::QueryCanceled
          render 'tramway/plugins/solid_queue/shared/timeout', status: :service_unavailable
        end

        def statement_timeout_supported?
          ::SolidQueue::Record.connection.adapter_name.match?(/postg/i)
        end

        def statement_timeout_ms
          Integer(ENV.fetch('TRAMWAY_SOLID_QUEUE_STATEMENT_TIMEOUT_MS', DEFAULT_TIMEOUT_MS))
        end
      end
    end
  end
end
