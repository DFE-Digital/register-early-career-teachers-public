class Events::SystemAuthor
  def system_author_params
    { author_type: "system" }
  end

  def dfe_user? = false
  def appropriate_body_user? = false
end
