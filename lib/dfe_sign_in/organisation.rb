module DfESignIn
  class Organisation
    attr_reader :id, :name, :urn

    def initialize(id:, name:, address:, closed_on:, urn: nil)
      @id = id
      @name = name
      @urn = urn
      @address = address
      @closed_on = closed_on
    end

    def self.from_response_body(array)
      array.map do |record|
        new(
          id: record.fetch("id"),
          name: record.fetch("name"),
          urn: record["urn"],
          address: record.fetch("address"),
          closed_on: record.fetch("closedOn")
        )
      end
    end
  end
end
