module AppropriateBodies
  class InductionPeriodsController < AppropriateBodiesController
    include MultiparameterDateErrorHandling

    def edit
      @induction_period = induction_period
    end

    def update
      @induction_period = induction_period
      service = update_induction_period_service
      service.update_induction_period!
      redirect_to ab_teacher_path(@induction_period.teacher), alert: "Induction period updated successfully"
    rescue Induction::Periods::UpdateInductionPeriod::RecordedOutcomeError => e
      @induction_period.errors.add(:base, e.message)
      render :edit, status: :unprocessable_content
    rescue ActiveRecord::RecordInvalid
      @induction_period = service&.induction_period
      render :edit, status: :unprocessable_content
    rescue ActiveRecord::MultiparameterAssignmentErrors => e
      @induction_period = service&.induction_period
      add_multiparameter_date_errors(induction_period, e, param_key: :induction_period)
      render :edit, status: :unprocessable_content
    end

  private

    def induction_period_params
      params.expect(
        induction_period: %i[
          started_on
          finished_on
          number_of_terms
          induction_programme
          training_programme
        ]
      )
    end

    def induction_period
      @induction_period ||= Induction::Periods::FindInductionPeriod.new(
        appropriate_body_period: @appropriate_body,
        teacher_id: params.expect(:teacher_id),
        induction_period_id: params.expect(:id)
      ).find
    end

    def update_induction_period_service
      Induction::Periods::UpdateInductionPeriod.new(
        author: current_user,
        induction_period:,
        params: induction_period_params
      )
    end
  end
end
