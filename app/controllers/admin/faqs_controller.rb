# frozen_string_literal: true

class Admin::FaqsController < Abstract::FrontendController
  before_action :authorize_faq_access
  before_action :set_channel

  def index
    @faq = @channel.faqs.build
    set_faqs
  end

  def create
    @faq = @channel.faqs.build(faq_params)

    if @faq.save
      redirect_to admin_channel_faqs_path(@channel), success: t(:'flash.success.faq_created'), status: :see_other
    else
      render_index_with_error(:'flash.error.faq_created')
    end
  end

  def update
    @faq = find_faq

    if @faq.update(faq_params)
      redirect_to admin_channel_faqs_path(@channel), success: t(:'flash.success.faq_updated'), status: :see_other
    else
      render_index_with_error(:'flash.error.faq_updated')
    end
  end

  def destroy
    if find_faq.destroy
      add_flash_message :success, t(:'flash.success.faq_deleted')
    else
      add_flash_message :error, t(:'flash.error.faq_deleted')
    end

    redirect_to admin_channel_faqs_path(@channel), status: :see_other
  end

  private

  def authorize_faq_access
    authorize! 'course.channel.edit'
  end

  def set_channel
    # params[:channel_id] may be the channel code or its UUID — by_identifier
    # handles both. On update/destroy, params[:id] is the faq id.
    @channel = CourseService::Channel
      .not_deleted
      .where(affiliated: false)
      .by_identifier(params[:channel_id])
      .take!
  end

  def find_faq
    faq_id = UUID4.try_convert(params[:id])&.to_s
    @channel.faqs.find_by(id: faq_id) || (raise Status::NotFound)
  end

  def faq_params
    params.expect(faq: Faq.localized_question_fields + Faq.localized_answer_fields)
  end

  def set_faqs
    @faqs = @channel.faqs.order_by_id
    @new_faq = @faq.new_record? ? @faq : @channel.faqs.build
  end

  def render_index_with_error(message)
    flash.now[:error] = Set[t(message)]
    set_faqs
    render :index, status: :unprocessable_content
  end
end
