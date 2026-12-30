# Acroform

Fill and inspect PDF forms (AcroForm) with HexaPDF.

`Acroform::Inspector` lists the fields of a fillable PDF, so you can see what a form
asks for. It takes the PDF as a path or a readable IO.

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
