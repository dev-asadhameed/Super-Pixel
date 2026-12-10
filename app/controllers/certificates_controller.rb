class CertificatesController < ApplicationController
  allow_roles :account_admin, :member

  def show
    @certificate = current_account.certificates.find_by!(public_id: params[:id])

    respond_to do |format|
      format.html
      format.json do
        send_data JSON.pretty_generate(@certificate.document), filename: "#{@certificate.public_id}.json", type: :json
      end
    end
  end
end
