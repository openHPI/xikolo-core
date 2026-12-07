# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Factories' do
  it 'can create records and build payloads with each trait', :aggregate_failures do
    records, payloads = FactoryBot.factories.partition do |factory|
      factory.build_class < ActiveRecord::Base
    end

    expect { FactoryBot.lint records, traits: true }.not_to raise_error
    expect { FactoryBot.lint payloads, traits: true, strategy: :build }.not_to raise_error
  end
end
