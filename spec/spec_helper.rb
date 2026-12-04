# frozen_string_literal: true

require 'debug'

RSpec.configure do |config|
  config.filter_run_excluding :benchmark unless ENV['BENCHMARK']

  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
    mocks.allow_message_expectations_on_nil = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
end
