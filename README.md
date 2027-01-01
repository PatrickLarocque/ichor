# Ichor

A translation library for [Blood](https://github.com/anomalyco/blood). It turns your message files into Blood code. A missing
message, value or locale is then a compile error. It works on a server, and in a browser with blood-web.

## Message files

Write one file per locale, in `.msg` or JSON. Ichor picks the format from the file extension. You can mix the two.

A `.msg` file follows the W3C [message resources](https://github.com/w3c/message-resources) proposal. Its messages use
[Unicode MessageFormat 2](https://unicode.org/reports/tr35/tr35-messageFormat.html) (MF2). This is `fr.msg`:

```ini
[cart]
title = Panier
greeting = Bonjour, {$name} !
items = .input {$count :integer} .match $count
    0   {{Votre panier est vide}}
    one {{{$count} article}}
    *   {{{$count} articles}}
```

A JSON file uses the MF2 syntax for values, and an object with `match` in place of `.match`. This is `en.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/PatrickLarocque/ichor/main/ichor.schema.json",
  "cart": {
    "title": "Cart",
    "greeting": "Hello, {$name}!",
    "items": {
      "match": "$count :integer",
      "0": "Your cart is empty",
      "one": "{$count} item",
      "*": "{$count} items"
    }
  }
}
```

The `$schema` line is optional. With it, your editor completes the file and marks errors as you type. Ichor checks every
file with or without it, and an error stops the Blood compile.

| Value | Type in Blood |
| --- | --- |
| `{$name}` | `str` |
| `{$count :integer}` | `i64` |
| `{$price :shop.Price}` | Your own type, with a `localize` function |

You can also match on your own enum, with its variants as the keys.

## Setup

Add the library to `package.blood`:

```blood
Dep { name: "ichor", source: .Git { url: "https://github.com/PatrickLarocque/ichor.git", branch: "main", path: "ichor" } }
```

Build the generator from a copy of this repository, then run it on the folder with your message files:

```sh
cd generator && blood build -o ~/.local/bin/ichor
ichor path/to/messages --watch
```

It writes `messages.gen.blood` in that folder. Commit that file. The folder also needs a Blood file of your own, because
Ichor takes the namespace from it.

## Use

```blood
fn cart_page(count: i64) -> str needs { Internationalization } {
    "${Cart.t(.Title)}: ${Cart.t(.Items { count })}"
}
```

On a server, choose the locale for each request:

```blood
let locale = Locale.preferred(accept_language) ?? .En
provide { Internationalization.WithLocale(locale) } { cart_page(count) }
```

In a browser, start with one locale and fetch the others when you need them:

```blood
let locales = ichor.Locales.start(Locale.Fr.texts())
if !locales.activate(.En) { /* fetch std.json.encode(Locale.En.texts()) from your server */ }
locales.load(received)
provide { Internationalization.WithTexts(locales.texts()) } { cart_page(count) }
```

## Languages

Ichor knows the plural forms and number formats of 213 languages and their regions. They come from version 48.2.0 of
[Unicode CLDR](https://cldr.unicode.org), under the [Unicode licence](ichor/UNICODE-LICENSE.txt). To update
them, unpack a newer `cldr-core` and `cldr-numbers-full` from npm:

```sh
for package in cldr-core cldr-numbers-full; do
  mkdir -p cldr-data/$package
  curl -L https://registry.npmjs.org/$package/-/$package-48.2.0.tgz | tar xz --strip-components=1 -C cldr-data/$package
done
blood run cldr -- cldr-data > cldr-data/table.blood && mv cldr-data/table.blood ichor/cldr.gen.blood
```

## Tests

Run `blood test`. [`examples`](examples) has a program for each format.
