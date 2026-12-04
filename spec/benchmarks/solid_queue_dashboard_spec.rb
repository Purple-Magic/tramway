# frozen_string_literal: true

require 'rails_helper'
require 'support/solid_queue_load_generator'

# Run with: BENCHMARK=1 BENCHMARK_JOBS=1000000 bundle exec appraisal rails-8.1 bundle exec rspec spec/benchmarks
# Meaningful on PostgreSQL; the default dummy database (SQLite) only checks the code path.
describe 'SolidQueue dashboard on a large dataset', :benchmark, type: :request do
  it 'answers every dashboard page in under 1 second' do
    SolidQueueLoadGenerator.call(jobs: Integer(ENV.fetch('BENCHMARK_JOBS', 20_000)))

    paths = ['/jobs', '/jobs?status=blocked', '/jobs?status=ready&queue_name=mailers', '/jobs?query=Mailer',
             '/jobs/queues']
    timings = paths.to_h do |path|
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      get path
      expect(response).to have_http_status(:ok)
      [path, Process.clock_gettime(Process::CLOCK_MONOTONIC) - started]
    end

    expect(timings.select { |_path, seconds| seconds >= 1.0 }).to be_empty
  end
end
