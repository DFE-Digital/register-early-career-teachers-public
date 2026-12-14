module Induction
  class ScenarioDocumentor
    attr_reader :client_name, :entries

    def initialize(client_name:, entries:)
      @client_name = client_name
      @entries = entries
    end

    def write(path:)
      sections = ["# #{client_name} induction scenarios"]
      teacher_rows = []

      sections << <<~NOTE
        > [!NOTE]
        >
        > The sandbox environment does not connect to the Teacher Records Service (TRS). It uses a dummy service to
        > replicate the TRS API and preserve state. This is not visible outside the induction API.
        >
        > When testing in Sandbox, you can use any date as the date of birth. The sandbox environment does not
        > validate the date of birth against teacher data.
        >
        > To test how your service handles a teacher not being found, use the TRN `9999999`. The API returns the same
        > response as it would when no matching teacher is found.
      NOTE

      # we only need the first TRN example of each scenario and the number of seeds per scenario to document them
      entries.each do |entry|
        scenario = entry.fetch(:scenario)
        first_trn = entry.fetch(:first_trn)
        count = entry.fetch(:count)

        last_trn = (first_trn.to_i + count - 1).to_s
        trn_range = [first_trn, last_trn].uniq.join(" - ")

        claimed_by_name = scenario.appropriate_body&.display_name

        teacher_rows << [trn_range, scenario.description, scenario.expectation, claimed_by_name || "none"]
      end

      sections << generate_table(["TRN", "Description", "Expectation", "Currently claimed by"], teacher_rows)

      path.dirname.mkpath
      path.write("#{sections.join("\n\n")}\n")
    end

  private

    def generate_table(headers, rows)
      [
        headers,
        headers.map { "----" },
        *rows
      ].each_with_index.map { |row, index|
        cells = index == 1 ? row : row.map(&:to_s)
        "| #{cells.join(' | ')} |"
      }.join("\n")
    end
  end
end
