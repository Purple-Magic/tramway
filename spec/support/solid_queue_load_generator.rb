# frozen_string_literal: true

# Bulk-generates SolidQueue rows (jobs plus ready/scheduled/blocked executions) for load testing the
# plugin dashboard. Usage: SolidQueueLoadGenerator.call(jobs: 1_000_000)
module SolidQueueLoadGenerator
  QUEUES = %w[default mailers telemetry_links imports exports].freeze
  CLASSES = %w[MailerJob ImportJob ExportJob Telemagic::MessageJob SyncJob].freeze
  BATCH = 5_000

  module_function

  def call(jobs:)
    now = Time.current
    (jobs / BATCH.to_f).ceil.times { |batch| insert_batch(batch, [BATCH, jobs - (batch * BATCH)].min, now) }
  end

  def insert_batch(batch, size, now)
    rows = Array.new(size) { |index| job_row((batch * BATCH) + index, now) }
    ids = SolidQueue::Job.insert_all(rows, returning: %w[id queue_name]).rows
    insert_executions(ids, now)
  end

  def job_row(index, now)
    { queue_name: QUEUES[index % QUEUES.size], class_name: CLASSES[index % CLASSES.size],
      active_job_id: SecureRandom.uuid, priority: 0, arguments: '{}', created_at: now, updated_at: now,
      finished_at: (now if (index % 10).zero?), scheduled_at: now }
  end

  def insert_executions(rows, now)
    rows.each_with_index.group_by { |(_id, _queue), index| index % 10 }.each do |kind, entries|
      next if kind.zero? # finished jobs have no execution

      insert_execution(kind, entries.map(&:first), now)
    end
  end

  def insert_execution(kind, rows, now)
    model, extra = execution_model(kind, now)
    columns = model.column_names.map(&:to_sym)
    model.insert_all(rows.map do |id, queue|
      { job_id: id, queue_name: queue, priority: 0, created_at: now }.merge(extra).slice(*columns)
    end)
  end

  def execution_model(kind, now)
    case kind
    when 1..2 then [SolidQueue::ScheduledExecution, { scheduled_at: now + 1.hour }]
    when 3..4 then [SolidQueue::BlockedExecution, { concurrency_key: 'key', expires_at: now + 1.hour }]
    else [SolidQueue::ReadyExecution, {}]
    end
  end
end
