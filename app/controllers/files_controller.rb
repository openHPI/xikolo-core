# frozen_string_literal: true

class FilesController < ApplicationController
  def avatar
    user = Xikolo::Account::User.find params[:id]
    Acfs.run
    if user.present? && user.avatar_url
      url = user.avatar_url
    else
      url = view_context.image_url("defaults/#{requested_user_image_size}.png")
    end
    imagecrop_params = params.permit(:height, :width).to_h.compact
    if imagecrop_params.any?
      redirect_external Imagecrop.transform(url, {'gravity' => 'ce'}.merge(imagecrop_params))
    else
      redirect_external(url)
    end
  end

  def logo
    expires_in 1.month, public: true

    image = case params[:email]
              when 'newsletter' then 'mailers/newsletter/logo-black.png'
              when nil then 'logo.png'
              else 'logo_mail.png'
            end
    redirect_external view_context.image_url(image), status: :see_other
  end

  def favicon
    expires_in 1.month, public: true
    redirect_external view_context.image_url('favicon.ico'), status: :see_other
  end

  private

  USER_IMAGE_SIZES = {
    'user_small'  => 60,
    'user_medium' => 100,
    'user_large'  => 200,
  }.freeze
  private_constant :USER_IMAGE_SIZES

  def requested_user_image_size
    return 'user_medium' unless USER_IMAGE_SIZES.key? params[:size]

    params[:size]
  end
end
