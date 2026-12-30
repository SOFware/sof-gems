# Acroform

Fill and inspect PDF forms (AcroForm) with HexaPDF.

`Acroform::Inspector` lists the fields of a fillable PDF, so you can see what a form
asks for and write a mapping for it. `Acroform::Filler` takes that mapping and a hash of
data and returns the filled PDF. Both take the PDF as a path or a readable IO.

## Usage

### Inspecting a form

```ruby
Acroform::Inspector.fields("form.pdf")
# => [#<data Acroform::Inspector::Field name="FullName", type=:single_line_text_field, ...>, ...]
```

Fields come back in reading order: by page, then top to bottom, then left to right.
Each `Field` carries:

- `name`: the full field name, such as `"Address.City"` for a nested field
- `type`: HexaPDF's concrete field type (`:single_line_text_field`, `:check_box`, ...)
- `value`: the current value
- `options`: the selectable values of a checkbox, radio or choice field; nil otherwise
- `read_only`, `required`: the field's flags
- `tooltip`: the field's `/TU` name, nil when it has none
- `page`: 1-based; nil when the field has no placed widget
- `position`: a coarse locator such as `"top-left"`; nil when the field has no placed widget

### Filling a form

```ruby
mapping = {bindings: {"FullName" => {data: "name"}, "Agree" => {data: "agreed"}}}

pdf = Acroform::Filler.new("form.pdf", mapping).fill(name: "Jane Doe", agreed: true)
File.binwrite("filled.pdf", pdf)
```

`fill` returns the PDF as a binary string. The data is a hash of values, with arrays of
hashes for repeating sections. The mapping says which values go into which fields. Keys
in the mapping and the data may be strings or symbols.

```ruby
{
  flatten: true,                                      # optional, default false
  bindings: {
    "Name" => {data: "name"},                         # text or choice field
    "Title" => {data: "title", transform: "upcase"},
    "Billing" => {data: "contacts", key: "Billing"},  # a value from a nested hash
    "Notes" => {data: "notes", fit: true},            # auto-size the font to the box
    "Remarks" => {data: "remarks", multiline: true},  # wrap long text
    "Status" => {const: "Approved"},                  # a literal value
    "Agree" => {data: "agree", on: "yes"},            # checkbox
    "Level" => {data: "level", map: {"hi" => "High"}} # radio, data value to export value
  },
  repeats: [
    {list: "items", rows: 12, start: 1,
     fields: {"Qty_%d" => {item: "qty"}, "Item_%d" => "name"}},
    # Or name each row's field when the form doesn't number them consistently:
    {list: "dates", rows: 3,
     fields: {"date" => {item: "on", names: ["Date", "Date2", "Date3"]}}}
  ]
}
```

- `flatten: true` bakes the values into the page and removes the form.
- Transforms: `upcase`, `downcase`, `titleize`, `date` (`date:%d %b %Y`, default
  `%Y-%m-%d`) and `join` (`join:/`, default `", "`). An unknown one raises
  `Acroform::Filler::Error`, as does a template with no form.
- A checkbox without `on` is checked by any value except nil, false, empty,
  `"false"` and `"0"`.
- `fit: true` on a multiline field also steps the font down until the last line clears
  the box, which HexaPDF's own auto-fit doesn't always do.
- `repeats` fills `rows` rows (default: the list's length), numbered from `start`
  (default 1). A row field given as a string is the `item` it reads.
- Every text field is left-justified, so filled and hand-entered values line up.
- A mapped field the template lacks is skipped, so variants of a form that omit
  fields still fill.

Set `Acroform.logger` (to `Rails.logger`, say) to log skipped fields and radio
values a field doesn't offer, at debug level.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "acroform"
end
```

Acroform is MIT-licensed, but it depends on [HexaPDF](https://hexapdf.gettalong.org),
which is licensed under the AGPL-3.0 or a commercial license. Make sure your use of
HexaPDF fits one of them.

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
