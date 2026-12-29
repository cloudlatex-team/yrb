# frozen_string_literal: true

require "base64"

RSpec.describe "Updates to a deleted shared type" do
  def bytes(encoded)
    Base64.strict_decode64(encoded).unpack("C*")
  end

  let(:base) { "AQOA2JjqBgAnAQhmaWxlLW1hcAExAicBCGZpbGUtbWFwATICBACA2JjqBgEEa2VlcAA=" }
  let(:deletion) { "AAGA2JjqBgEAAQ==" }
  let(:late_updates) do
    [
      "AQHk8e6+AQAEAIDYmOoGAAF4AA==",
      "AQHk8e6+AQGE5PHuvgEAAXkA",
      "AQHk8e6+AQKEgNiY6gYFByBlZGl0ZWQA"
    ]
  end

  it "keeps the document encodable and preserves the other types" do
    doc = Y::Doc.new
    [base, deletion, *late_updates].each do |update|
      doc.sync(bytes(update))
      doc.commit
      doc.diff
    end

    restored = Y::Doc.new
    restored.sync(doc.diff)
    files = restored.get_map("file-map").to_h
    files.each_value { |text| text.document = restored }

    expect(files.transform_values(&:to_s)).to eql("2" => "keep edited")
  end

  it "rejects an update that declares an oversized delete set" do
    doc = Y::Doc.new

    expect { doc.sync([0, 1, 1, 0xFF, 0xFF, 0xFF, 0x7A]) }
      .to raise_error(RuntimeError, /cannot decode update/)
  end
end
