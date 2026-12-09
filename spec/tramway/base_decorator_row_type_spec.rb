# frozen_string_literal: true

require 'rails_helper'

describe Tramway::BaseDecorator, '#row_type' do
  it 'returns nil by default' do
    expect(described_class.new(Object.new).row_type).to be_nil
  end
end
