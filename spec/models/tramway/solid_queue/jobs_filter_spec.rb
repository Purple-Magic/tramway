# frozen_string_literal: true

require 'rails_helper'

describe Tramway::SolidQueue::JobsFilter do
  before do
    Rails.cache.clear
    SolidQueue::Job.destroy_all
  end

  def create_job(class_name: 'ExampleJob', queue_name: 'default')
    SolidQueue::Job.create!(queue_name:, class_name:, active_job_id: SecureRandom.uuid, arguments: {})
  end

  describe '#status_counts' do
    it 'caps every counter instead of counting the whole table' do
      stub_const("#{described_class}::COUNT_LIMIT", 2)
      4.times { create_job }

      expect(described_class.new.status_counts['ready']).to eq(3)
    end

    it 'counts below the cap exactly' do
      2.times { create_job }

      expect(described_class.new.status_counts).to include('ready' => 2, 'failed' => 0)
    end
  end

  describe '#jobs' do
    it 'searches class names by prefix only' do
      create_job(class_name: 'MailerJob')

      expect(described_class.new('query' => 'Mail').jobs.count).to eq(1)
      expect(described_class.new('query' => 'ailer').jobs.count).to eq(0)
    end

    it 'does not use DISTINCT' do
      expect(described_class.new('status' => 'ready').jobs.to_sql).not_to include('DISTINCT')
    end
  end

  describe '#page' do
    it 'paginates by id without OFFSET or COUNT' do
      jobs = Array.new(5) { create_job }.reverse
      filter = described_class.new

      first = filter.page(per: 2)
      second = filter.page(before_id: first.next_before_id, per: 2)
      back = filter.page(after_id: second.prev_after_id, per: 2)

      expect(first.jobs.map(&:id)).to eq(jobs.first(2).map(&:id))
      expect(second.jobs.map(&:id)).to eq(jobs[2, 2].map(&:id))
      expect(back.jobs.map(&:id)).to eq(first.jobs.map(&:id))
      expect(first.prev_after_id).to be_nil
    end

    it 'has no next page on the last page' do
      create_job

      expect(described_class.new.page(per: 2).next_before_id).to be_nil
    end

    it 'loads statuses without N+1 queries' do
      5.times { create_job }
      page = described_class.new.page

      queries = []
      callback = ->(*, payload) { queries << payload[:sql] unless payload[:name] == 'SCHEMA' }
      ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') do
        page.jobs.each(&:status)
      end

      expect(queries).to be_empty
    end
  end

  describe '#filter_options' do
    it 'lists recent queues and classes, plus the currently selected ones' do
      create_job(queue_name: 'mailers', class_name: 'MailerJob')

      queues, classes = described_class.new('queue_name' => 'old_queue').filter_options

      expect(queues).to eq(%w[mailers old_queue])
      expect(classes).to eq(%w[MailerJob])
    end
  end
end
