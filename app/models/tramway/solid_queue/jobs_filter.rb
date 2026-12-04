# frozen_string_literal: true

module Tramway
  module SolidQueue
    # Shared status/queue/class/search filtering for SolidQueue jobs, used by both the
    # jobs controller (for the index page) and the background jobs that process a
    # filtered set of jobs (e.g. "Destroy all"), since a job's `perform` only receives
    # plain serializable arguments, not a live `ActionController::Parameters`.
    class JobsFilter
      STATUS_FILTERS = {
        'ready' => ->(relation) { relation.where(id: ::SolidQueue::ReadyExecution.select(:job_id)) },
        'claimed' => ->(relation) { relation.where(id: ::SolidQueue::ClaimedExecution.select(:job_id)) },
        'scheduled' => ->(relation) { relation.where(id: ::SolidQueue::ScheduledExecution.select(:job_id)) },
        'blocked' => ->(relation) { relation.where(id: ::SolidQueue::BlockedExecution.select(:job_id)) },
        'failed' => ->(relation) { relation.where(id: ::SolidQueue::FailedExecution.select(:job_id)) },
        'finished' => ->(relation) { relation.finished }
      }.freeze

      # Status counters stop counting at this number, so a huge table never costs a full scan.
      COUNT_LIMIT = 10_000
      COUNTS_CACHE_TTL = 15.seconds
      OPTIONS_SAMPLE_SIZE = 5_000
      OPTIONS_CACHE_TTL = 60.seconds
      LIST_COLUMNS = %i[id class_name queue_name active_job_id priority scheduled_at finished_at].freeze
      EXECUTIONS = %i[
        ready_execution claimed_execution scheduled_execution blocked_execution failed_execution
      ].freeze

      def initialize(filters = {})
        @filters = filters.to_h.stringify_keys
      end

      def jobs
        relation = apply_status_filter(::SolidQueue::Job.all)
        relation = relation.where(queue_name: filters['queue_name']) if filters['queue_name'].present?
        relation = relation.where(class_name: filters['class_name']) if filters['class_name'].present?

        apply_search(relation)
      end

      # One page of jobs, newest first, using keyset pagination (no OFFSET, no total COUNT).
      # Returns a Tramway::SolidQueue::JobsPage with executions preloaded (no N+1 on `job.status`).
      def page(before_id: nil, after_id: nil, per: JobsPage::PER_PAGE)
        JobsPage.build(jobs.select(*LIST_COLUMNS), before_id:, after_id:, per:)
      end

      def status_counts
        Rails.cache.fetch('tramway/solid_queue/status_counts', expires_in: COUNTS_CACHE_TTL) do
          STATUS_FILTERS.transform_values { |scope| scope.call(::SolidQueue::Job.all).limit(COUNT_LIMIT + 1).count }
        end
      end

      # Queue / class names for the filter dropdowns, taken from the most recent jobs only
      # (never a DISTINCT over the whole table) and cached briefly.
      def filter_options
        names = Rails.cache.fetch('tramway/solid_queue/filter_options', expires_in: OPTIONS_CACHE_TTL) do
          ::SolidQueue::Job.order(id: :desc).limit(OPTIONS_SAMPLE_SIZE).pluck(:queue_name, :class_name)
        end

        [options_for(names.map(&:first), 'queue_name'), options_for(names.map(&:last), 'class_name')]
      end

      private

      attr_reader :filters

      def options_for(values, key)
        (values + [filters[key]]).compact_blank.uniq.sort
      end

      def apply_status_filter(relation)
        STATUS_FILTERS.fetch(filters['status']) { ->(rel) { rel } }.call(relation)
      end

      def apply_search(relation)
        query = filters['query'].to_s.strip

        return relation if query.blank?
        return relation.where(id: query) if query.match?(/\A\d+\z/)

        prefix = "#{::SolidQueue::Job.sanitize_sql_like(query)}%"
        relation.where('class_name LIKE :query OR active_job_id LIKE :query', query: prefix)
      end
    end
  end
end
