# frozen_string_literal: true

require 'rails_helper'

describe 'Tramway SolidQueue Plugin Queues', type: :request do
  before do
    SolidQueue::Job.destroy_all
    SolidQueue::Pause.destroy_all
  end

  describe 'GET /queues' do
    it 'lists the queues used by existing jobs' do
      SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)

      get '/jobs/queues'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('mailers')
    end

    it 'wraps the queue table in an auto-refresh target, so the page updates without reload' do
      SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)

      get '/jobs/queues'

      expect(response.body).to include('id="tramway-solid-queue-queues-table"')
      expect(response.body).to include('data-controller="tramway--auto-refresh"')
    end

    it 'shows the throughput of jobs finished in the last 5 minutes' do
      job = SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)
      job.update!(finished_at: 1.minute.ago)

      get '/jobs/queues'

      expect(response.body).to include('0.2/min')
    end

    it 'shows jobs currently running (claimed) on the queue, even when its ready size is 0' do
      job = SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)
      job.ready_execution.destroy!
      process = SolidQueue::Process.register(kind: 'Worker', pid: 1, name: 'worker-1', hostname: 'test')
      SolidQueue::ClaimedExecution.create!(job:, process:)

      get '/jobs/queues'

      queue_row = response.parsed_body.css('.div-table-row').find { |row| row.text.include?('mailers') }
      cells = queue_row.css('.div-table-cell').map { |cell| cell.text.strip }
      expect(cells[1]).to eq('0')
      expect(cells[2]).to eq('1')
    end
  end

  describe 'GET /queues/:name' do
    it 'links queue names and lists the queue jobs' do
      SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)
      SolidQueue::Job.create!(queue_name: 'other', class_name: 'OtherJob', active_job_id: SecureRandom.uuid)

      get '/jobs/queues'
      expect(response.body).to include('href="/jobs/queues/mailers"')

      get '/jobs/queues/mailers'
      expect(response.body).to include('MailerJob')
      expect(response.body).not_to include('OtherJob')
    end
  end

  describe 'DELETE /queues/:name/jobs/:job_id' do
    it 'removes the job from the queue' do
      job = SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)

      delete "/jobs/queues/mailers/jobs/#{job.id}"

      expect(response).to redirect_to('/jobs/queues/mailers')
      expect(SolidQueue::Job.exists?(job.id)).to be(false)
    end
  end

  describe 'POST /queues/:name/pause' do
    it 'pauses the queue' do
      SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)

      post '/jobs/queues/mailers/pause'

      expect(response).to redirect_to('/jobs/queues')
      expect(SolidQueue::Queue.find_by_name('mailers')).to be_paused
    end
  end

  describe 'POST /queues/:name/resume' do
    it 'resumes a paused queue' do
      SolidQueue::Job.create!(queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid)
      SolidQueue::Queue.find_by_name('mailers').pause

      post '/jobs/queues/mailers/resume'

      expect(response).to redirect_to('/jobs/queues')
      expect(SolidQueue::Queue.find_by_name('mailers')).not_to be_paused
    end
  end

  describe 'POST /queues/:name/clear' do
    it 'clears all jobs from the queue' do
      SolidQueue::Job.create!(
        queue_name: 'mailers', class_name: 'MailerJob', active_job_id: SecureRandom.uuid, arguments: {}
      )

      post '/jobs/queues/mailers/clear'

      expect(response).to redirect_to('/jobs/queues')
      expect(SolidQueue::Job.where(queue_name: 'mailers').count).to eq(0)
    end
  end
end
