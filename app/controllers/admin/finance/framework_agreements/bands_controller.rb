module Admin::Finance::FrameworkAgreements
  class BandsController < Admin::Finance::BaseController
    include BandsHelper

    before_action :set_framework_agreement
    before_action :set_band, only: %i[edit update destroy]
    before_action :redirect_unless_bands_can_be_added, only: %i[new create edit update]
    before_action :redirect_unless_bands_can_be_removed, only: :destroy
    before_action :redirect_unless_band_is_editable, only: %i[edit update]
    before_action :redirect_unless_band_is_deletable, only: %i[destroy]

    def index
      set_breadcrumbs
      @bands = @framework_agreement.bands
    end

    def new
      set_breadcrumbs
      @band = @framework_agreement.bands.new
    end

    def create
      @band = FrameworkAgreements::Bands::Create.new(
        author: current_user,
        framework_agreement: @framework_agreement,
        capacity: band_params[:capacity],
        fee_per_declaration: band_params[:fee_per_declaration],
        output_fee_percentage: band_params[:output_fee_percentage]
      ).create!

      redirect_to bands_path, notice: "#{band_label(band: @band)} added"
    rescue ActiveRecord::RecordInvalid => e
      @band = e.record
      @band.assign_attributes(band_params)
      set_breadcrumbs
      render :new, status: :unprocessable_content
    end

    def edit
      set_breadcrumbs(band_label(band: @band) => "#")
    end

    def update
      FrameworkAgreements::Bands::Update.new(
        author: current_user,
        band: @band,
        capacity: band_params[:capacity]
      ).update!

      redirect_to bands_path, notice: "Band updated"
    rescue ActiveRecord::RecordInvalid
      set_breadcrumbs(band_label(band: @band) => "#")
      render :edit, status: :unprocessable_content
    end

    def destroy
      label = band_label(band: @band)
      FrameworkAgreements::Bands::Destroy.new(author: current_user, band: @band).destroy!

      redirect_to bands_path, notice: "#{label} deleted"
    rescue FrameworkAgreements::Bands::Destroy::DeletionError => e
      redirect_to bands_path, flash: { error: e.message }
    end

  private

    def set_framework_agreement
      @framework_agreement = FrameworkAgreement
        .includes(:contract_period, :lead_provider)
        .find(params.expect(:framework_agreement_id))
    end

    def set_band
      @band = @framework_agreement.bands
        .includes(:band_terms)
        .find(params.expect(:id))
    end

    def set_breadcrumbs(extras = {})
      @breadcrumbs = {
        "Finance" => admin_finance_path,
        "Contract periods" => admin_contract_periods_path,
        @framework_agreement.contract_period_year.to_s => admin_contract_period_path(contract_period),
        @framework_agreement.lead_provider_name => bands_path,
      }.merge(extras)
    end

    def band_params
      params.expect(framework_agreement_band: %i[capacity fee_per_declaration output_fee_percentage])
    end

    def contract_period
      @contract_period ||= @framework_agreement.contract_period
    end

    def redirect_unless_bands_can_be_added
      return if @framework_agreement.bands_can_be_added?

      redirect_to bands_path,
                  flash: { error: "Bands cannot be added or changed once payments have been frozen for the contract period" }
    end

    def redirect_unless_bands_can_be_removed
      unless @framework_agreement.bands_can_be_removed?
        redirect_to admin_contract_period_framework_agreement_bands_path(contract_period, @framework_agreement),
                    flash: {
                      error: "Bands cannot be deleted once a contract is in place or the contract period has begun"
                    }
      end
    end

    def redirect_unless_band_is_editable
      unless @band.editable?
        redirect_to admin_contract_period_framework_agreement_bands_path(contract_period, @framework_agreement),
                    flash: {
                      error: "Only the last band can be modified"
                    }
      end
    end

    def redirect_unless_band_is_deletable
      unless @band.deletable?
        redirect_to admin_contract_period_framework_agreement_bands_path(contract_period, @framework_agreement),
                    flash: {
                      error: "Only the last band can be deleted"
                    }
      end
    end

    def band_path(band)
      admin_contract_period_framework_agreement_band_path(contract_period, @framework_agreement, band)
    end

    def bands_path
      admin_contract_period_framework_agreement_bands_path(contract_period, @framework_agreement)
    end
  end
end
