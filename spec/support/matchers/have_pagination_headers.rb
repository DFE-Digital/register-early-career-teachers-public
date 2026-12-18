RSpec::Matchers.define :have_pagination_headers do
  match do |response|
    @problem = []

    link_header = response.headers["link"]

    if link_header.blank?
      @problem = "no link header found"
    else
      links = link_header.split(", ")
      unless links.all? { |link| link.match?(/rel="(first|last|prev|next)"\z/) }
        @problem = "found unexpected relation type"
      end
    end

    @problem.empty?
  end

  failure_message do
    "expected the response to contain pagination links but, #{@problem}."
  end
end
