# frozen_string_literal: true

module Tramway
  module Plugins
    module SolidQueue
      # Lists, filters and manages SolidQueue jobs for the plugin dashboard
      class JobsController < ApplicationController
        def index
          @jobs_page = guarded(:jobs) { jobs_filter.page(before_id: params[:before_id], after_id: params[:after_id]) }
          @status_counts = guarded(:counts) { jobs_filter.status_counts }
          @queue_names, @class_names = guarded(:options) { jobs_filter.filter_options } || [[], []]
        end

        def show
          @job = job
        end

        def destroy
          job.destroy

          redirect_to jobs_path, notice: t('tramway.plugins.solid_queue.notices.destroyed')
        end

        def retry
          job.retry

          redirect_to jobs_path, notice: t('tramway.plugins.solid_queue.notices.retried')
        end

        def discard
          job.discard

          redirect_to jobs_path, notice: t('tramway.plugins.solid_queue.notices.discarded')
        end

        def bulk_retry
          Tramway::SolidQueue::BulkRetryJob.perform_later(selected_job_ids)

          redirect_to jobs_path, notice: t('tramway.plugins.solid_queue.notices.bulk_retry_enqueued')
        end

        def bulk_discard
          Tramway::SolidQueue::BulkDiscardJob.perform_later(selected_job_ids)

          redirect_to jobs_path, notice: t('tramway.plugins.solid_queue.notices.bulk_discard_enqueued')
        end

        def bulk_destroy
          Tramway::SolidQueue::BulkDestroyJob.perform_later(selected_job_ids)

          redirect_to jobs_path, notice: t('tramway.plugins.solid_queue.notices.bulk_destroy_enqueued')
        end

        def destroy_all
          Tramway::SolidQueue::DestroyAllJob.perform_later(filter_params)

          redirect_to jobs_path(request.query_parameters.except('page', 'before_id', 'after_id')),
                      notice: t('tramway.plugins.solid_queue.notices.destroy_all_enqueued')
        end

        private

        # Runs one page section in its own savepoint; a slow section is reported in `@degraded`
        # and renders as a placeholder, so the rest of the page always shows.
        def guarded(section, &)
          ::SolidQueue::Record.transaction(requires_new: true, &)
        rescue ActiveRecord::QueryCanceled
          (@degraded ||= []) << section
          nil
        end

        def job
          @job ||= ::SolidQueue::Job.find(params.expect(:id))
        end

        def jobs_filter
          @jobs_filter ||= Tramway::SolidQueue::JobsFilter.new(filter_params)
        end

        def filter_params
          params.permit(:status, :queue_name, :class_name, :query).to_h
        end

        def selected_job_ids
          Array(params[:job_ids]).map(&:to_i)
        end
      end
    end
  end
end
