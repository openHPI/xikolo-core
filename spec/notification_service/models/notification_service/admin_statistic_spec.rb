# frozen_string_literal: true

require 'spec_helper'

describe NotificationService::AdminStatistic, type: :model do
  subject(:statistic) { described_class.new }

  before do
    create_list(:helpdesk_ticket, 5)
    create_list(:helpdesk_ticket, 5, :today)
  end

  it 'counts course enrollments across the platform' do
    course = create(:course, end_date: nil)
    create(:'course_service/enrollment', course:)

    expect(statistic.platform_enrollments).to eq(1)
  end

  it 'counts helpdesk tickets (total and per day)' do
    expect(statistic.helpdesk.ticket_count).to eq 10
    expect(statistic.helpdesk.ticket_count_last_day).to eq 5
  end
end
