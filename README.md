# Ichor

Ichor is a translation library for [Blood](https://github.com/anomalyco/blood). You write one set of message
files per locale, in `.msg` or JSON. Ichor generates Blood code from them, so the compiler checks every message name,
value and locale.

It works in a browser with blood-web and on a server.

The format relies on two specifications. [Unicode MessageFormat 2](https://unicode.org/reports/tr35/tr35-messageFormat.html)
(MF2) defines the text of each message and is stable. [Message resources](https://github.com/w3c/message-resources) defines
the file around the messages. It is an early W3C proposal and can still change.

## Example

```ini
# fr.msg
[cart]
title = Panier
items = .input {$count :integer} .match $count
    0   {{Votre panier est vide}}
    one {{{$count} article}}
    *   {{{$count} articles}}
pay = Payer {$total :shop.Price}
```

```blood
fn cart_page(count: i64, total: Price) -> str needs { Internationalization } {
    std.text.join([Cart.t(.Title), Cart.t(.Items { count }), Cart.t(.Pay { total })], "\n")
}

provide { Internationalization.WithLocale(.Fr) } { cart_page(3, total) }
```

`[cart]` becomes the enum `Cart`, each message becomes a variant, and each `{$value}` becomes a typed field. Code inside
`provide` uses the locale you gave it, so you don't pass the locale to each function. A function that shows text declares
`needs { Internationalization }`.

## Install

Add the library to your `package.blood`:

```blood
Dep { name: "ichor", source: .Git { url: "https://github.com/PatrickLarocque/ichor.git", branch: "main", path: "ichor" } }
```

`package.lock` keeps the exact commit. `blood pkg update ichor` moves to the latest one.

Build the generator from a copy of this repository:

```sh
cd msg && blood build -o ~/.local/bin/ichor
```

Then run it on the folder that has your message files:

```sh
ichor path/to/messages            # once
ichor path/to/messages --watch    # each time a file changes
```

It writes `messages.gen.blood` in that folder. Commit this file. The folder also needs a Blood file of your own, because
Ichor reads the namespace from it.

## Locales

The files define the locales. With `en.msg` and `fr.msg`, Ichor generates:

| Name | Use |
| --- | --- |
| `enum Locale { En, Fr }` | The locales you support |
| `Locale.preferred(text)` | The first supported locale in a tag such as `fr-CA`, or in an `Accept-Language` header |
| `Locale.tag(locale)` | The tag, such as `"fr"` |
| `Locale.texts(locale)` | All the text of one locale, to send to a browser or to start one with |
| `Internationalization.WithLocale(locale)` | Uses text compiled into the program |
| `Internationalization.WithTexts(texts)` | Uses text loaded while the program runs |

To add a locale, add its file. Code that matches on `Locale` then doesn't compile until it handles the new one.

### On a server

Choose the locale for each request:

```blood
let locale = Locale.preferred(accept_language) ?? .En
provide { Internationalization.WithLocale(locale) } { cart_page(count, total) }
```

### In a browser

Start with one locale and load the others when someone chooses them. Only the locales that your code names in `texts` are
compiled into the module. Keep `ichor.Locales` in the state of your app:

```blood
pub struct State { locales: ichor.Locales<Locale> }

State { locales: ichor.Locales.start(Locale.Fr.texts()) }
```

One locale is active at a time. `activate` returns `false` when its text isn't loaded yet:

```blood
if !state.locales.activate(locale) { to.fetch(web.Request.get("/${locale.tag()}.json")) }
```

When the response arrives, load it. The page keeps the previous locale until then:

```blood
state.locales.load(std.json.decode<ichor.Texts<Locale>>(response.text())?)
```

Use the active locale where you draw:

```blood
provide { Internationalization.WithTexts(state.locales.texts()) } { cart(mut v, state.count) }
```

The server creates the JSON with `std.json.encode(Locale.En.texts())`. `load` ignores text from a build that has
different messages.

## Message files

Name files `fr.msg`, or `cart.fr.msg` to split a locale into several files. They follow the message resources proposal:

- Each line is `key = message`. Indented lines continue the message above.
- `[cart]` puts the keys below it in the enum `Cart`.
- Lines that start with `#` or `@` are ignored.

### JSON

You can use `fr.json` in place of `fr.msg`. Ichor chooses the reader by the file extension, and generates the same code for
both. One locale can use JSON while another uses `.msg`.

```json
{
  "$schema": "https://raw.githubusercontent.com/PatrickLarocque/ichor/main/ichor.schema.json",
  "cart": {
    "title": "Panier",
    "items": {
      "match": "$count :integer",
      "0": "Votre panier est vide",
      "one": "{$count} article",
      "*": "{$count} articles"
    }
  }
}
```

An object inside a section is a message that chooses between texts. `match` names the value to choose by. The other keys are
the same as in `.msg`. To choose by two values, write `"match": "$count :integer $status :shop.Status"` and keys such as
`"one open"`.

`$schema` is optional. It gives completion and checks the shape of the file in your editor. JSON has no comments, so use
`.msg` if you need them.

## Messages

Messages use this part of MF2:

| In a message | In Blood |
| --- | --- |
| `{$who}` | A field `who: str` |
| `{$count :integer}` | A field `count: i64`, shown with the locale's thousands separator |
| `{$total :shop.Price}` | A field `total: shop.Price`, shown by your `localize` function |
| `.match $count` with `0`, `one`, `few`, `many`, `*` | Chooses by exact number, then by the locale's plural rule |
| `.input {$status :shop.Status} .match $status` with `open`, `closed` | Chooses by the variant of your enum |

`localize` takes your value and returns the text for the current locale:

```blood
pub fn Price.localize(price: Price) -> str needs { Internationalization } {
    match Internationalization.locale() { .Fr => "${price.dollars} $$", .En => "$$${price.dollars}" }
}
```

Ichor doesn't support `.local`, markup, decimals, currencies, dates or ordinals. For those, use a type with `localize`, or
pass a `str` that is already formatted.

## Errors

The generator writes any mistake into `messages.gen.blood`, so your program doesn't compile until you fix it. The error
shows the file and the message:

```
expected `()`, found `str`
priv const MISTAKE: () = "`cart.pay` takes `total: shop.Price` in `fr` and not in `en`"
```

Keep `ichor path/to/messages --watch` running, or run `ichor` before each build. Blood can't see a change to a message file
until the generator has run.

The generator reports:

- a message that one locale has and another doesn't
- a value that is missing in one locale, or has another type there
- a plural form that the language doesn't have, such as `few` in English
- a number `.match` without `*`

The Blood compiler reports:

- a wrong message name, or a value of the wrong type
- an enum variant that a message doesn't cover
- a type used in a message that has no `localize`

## Tests

```sh
cd ichor && blood test
cd msg && blood test
cd example && blood run
```

`msg/icu_tests.blood` compares plural rules and thousands separators with ICU 78 for 47 languages. Negative numbers always
use `-`, although a few languages use a different sign.

## Credits

The `t` function and the use of enum variants for messages come from [Parla](https://github.com/parlajs/parla-blood).
