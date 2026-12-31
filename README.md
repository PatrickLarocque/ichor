# Ichor

Translations for [Blood](https://github.com/anomalyco/blood) that the compiler checks. Ichor is what the gods have for
blood.

You write one `.msg` file per language. Ichor turns them into plain Blood as you save, so a page asks for a message by
name, with typed values, in whatever language the visitor has.

```ini
# messages/fr.msg
[cart]
title = Panier
items = .input {$count :integer} .match $count
    0   {{Votre panier est vide}}
    one {{{$count} article}}
    *   {{{$count} articles}}
pay = Payer {$total :shop.Price}
```

```blood
fn cart_page(count: i64, total: Price) -> str needs { ichor.Locale } {
    std.text.join([Cart.t(.Title), Cart.t(.Items { count }), Cart.t(.Pay { total })], "\n")
}
```

## Choose the language once

```blood
let i18n = ichor.I18n.init(LANGUAGES, FR, preferred)

provide { ichor.Locale.Of(i18n.catalog()) } { cart_page(count, total) }
```

`LANGUAGES`, `FR` and `EN` come from your files. `preferred` is a language tag or a whole `Accept-Language` header, and
the closest language you have wins. Everything called inside `provide` speaks that language. Blood has no global
variables, so a function that shows text says `needs { ichor.Locale }`, but it never takes the language as a parameter.

**In a browser**, keep `i18n` in the state of your app. Only the catalogs you name are compiled in, so name the first one
and fetch the others when someone asks for them:

```blood
state.i18n.choose("en")
if state.i18n.missing() is .Some(language) { state.asked = .Some(to.fetch(web.Request.get("/$language.json"))) }

state.i18n.add(std.json.decode<ichor.Catalog>(response.text())?)
```

Until a catalog arrives, the page stays in the language it has. Your server answers with `std.json.encode(EN)`. Serve
the catalogs and the module from the same build, because messages are found by position.

**On a server**, add every catalog when it starts, and pick one per request:

```blood
provide { ichor.Locale.Of(i18n.catalog_for(accept_language)) } { cart_page(count, total) }
```

## Set it up

```blood
Dep { name: "ichor", source: .Git { url: "https://github.com/PatrickLarocque/ichor.git", rev: "<commit>", path: "ichor" } }
```

Build the tool once from a copy of this repository, then leave it running while you work:

```sh
cd msg && blood build -o ~/.local/bin/ichor
ichor path/to/messages            # once
ichor path/to/messages --watch    # as you save
```

It writes `messages.gen.blood` in that folder, which also needs a Blood file of yours to say its namespace. Commit the
generated file.

## Messages

Files are named `fr.msg`, or `cart.fr.msg` to split them, and follow the W3C's draft of
[message resources](https://github.com/w3c/message-resources). Each line is `key = message`, and further indented lines go
on with the one above. `#` starts a comment, `[cart]` puts the keys under it in the enum `Cart`, and lines that start with
`@` are left alone.

A message is [Unicode MessageFormat 2](https://unicode.org/reports/tr35/tr35-messageFormat.html), or the part of it below.

| In the text | In Blood |
| --- | --- |
| `{$who}` | `who: str` |
| `{$count :integer}` | `count: i64`, with its thousands parted as the language does |
| `{$total :shop.Price}` | `total: shop.Price`, written by your `fn Price.localize(price: Price) -> str needs { ichor.Locale }` |
| `.match $count` with `0`, `one`, `few`, `many`, `*` | the plural that the language has for the number |
| `.input {$status :shop.Status} .match $status` with `open`, `closed`, or `*` | an enum of yours, whose variants must all be covered |

`.local`, markup, decimals, currencies, dates and ordinals are not there. A date is a value your own type writes, or a
`str` you already have, such as one that blood-web's `Cmds.format_intl` got from the browser.

## What it refuses

The tool stops at a message that a language does not have, a value that only one language takes, a plural that the
language does not have, such as `few` in English, and a number or a variant that nothing is said for. Blood stops at a
wrong name or type where a message is used, and at a new variant of your enum that no message covers.

## Test it

```sh
cd ichor && blood test
cd msg && blood test
cd example && blood run
```

`icu_tests.blood` compares plurals and thousands with ICU 78, for 47 languages. Negative numbers get a plain `-`, where
a few languages have a sign of their own.

## Thanks

[Parla](https://github.com/parlajs/parla-blood) showed that a message can be a variant and a page can call `t`.
