# frozen_string_literal: true

module Tramway
  module SolidQueue
    # A keyset-paginated page of jobs (ordered newest first by id). It never runs a COUNT:
    # it fetches one extra row to know whether there is a neighbouring page.
    class JobsPage
      PER_PAGE = 25

      attr_reader :jobs

      delegate :empty?, to: :jobs

      def self.build(relation, before_id:, after_id:, per:)
        new(relation, before_id:, after_id:, per:).tap(&:load)
      end

      def initialize(relation, before_id:, after_id:, per:)
        @relation = relation
        @before_id = before_id.presence&.to_i
        @after_id = after_id.presence&.to_i
        @per = per
      end

      def load
        records = fetch.to_a
        @extra = records.size > @per
        records = records.first(@per)
        @jobs = (going_back? ? records.reverse : records).tap { |page| preload(page) }
      end

      def next_before_id
        jobs.last&.id if older_page?
      end

      def prev_after_id
        jobs.first&.id if newer_page?
      end

      private

      def going_back?
        @after_id.present?
      end

      def older_page?
        going_back? ? jobs.any? : @extra
      end

      def newer_page?
        going_back? ? @extra : @before_id.present?
      end

      def fetch
        return @relation.where(id: ...@before_id).order(id: :desc).limit(@per + 1) if @before_id
        return @relation.where('solid_queue_jobs.id > ?', @after_id).order(id: :asc).limit(@per + 1) if going_back?

        @relation.order(id: :desc).limit(@per + 1)
      end

      def preload(page)
        ActiveRecord::Associations::Preloader.new(records: page, associations: JobsFilter::EXECUTIONS).call
      end
    end
  end
end
