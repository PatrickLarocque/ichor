# Ichor

Translations for [Blood](https://github.com/anomalyco/blood) that the compiler checks. Ichor is what the gods have for
blood.

You write each page's messages as plain text, one text per language. While Blood compiles, Ichor reads them and writes an
enum of them, and a function that gives the texts of one language. Nothing is parsed when the program runs, and a browser
needs only the language its reader chose.

```blood
@derive(ichor.Messages)
pub struct Cart {
    lang: Lang
    total: Cents
    fr: str = r#"
        title = Panier
        items = .input {$count :integer} .match $count
            0   {{Votre panier est vide}}
            one {{{$count} article}}
            *   {{{$count} articles}}
        pay   = Payer {$total}
    "#
    en: str = r#"
        title = Cart
        items = .input {$count :integer} .match $count
            0   {{Your cart is empty}}
            one {{{$count} item}}
            *   {{{$count} items}}
        pay   = Pay {$total}
    "#
}
```

```blood
let cart = Cart.texts(.Fr)
cart.t(.Title)
cart.t(.Items { count })  // count: i64
cart.t(.Pay { total })    // total: Cents
```

## Set it up

In `package.blood`:

```blood
Dep { name: "ichor", source: .Git { url: "https://github.com/PatrickLarocque/ichor.git", rev: "<commit>", path: "ichor" } }
```

Then, once in your app:

```blood
@derive(ichor.Language, Copy, Eq)
pub enum Lang { Fr, En }
```

A type of yours says how it reads, and any message can then take it:

```blood
impl ichor.Localize<Lang> for Cents {
    fn localize(value: Self, lang: Lang) -> str { ... }
}
```

## One language at a time

`Cart.texts(.Fr)` is plain data: a `Cart.Texts` with the lines of one language and nothing of the others. Give it JSON,
and a server can send it to the browser:

```blood
@derive impl std.Json for Cart.Texts;   // your `Lang` derives `std.Json` too

std.json.encode(Cart.texts(lang))
```

A browser that only calls `t` on the texts it received has no language compiled into it. To change language, fetch the
other `Cart.Texts` and draw the page with it. Send texts only to a browser built from the same source, because the lines
are found by position.

## Messages

Each line is `key = message`, as in the W3C's draft of
[message resources](https://github.com/w3c/message-resources). Further indented lines go on with the one above.
`#` starts a comment, `[section]` goes before the keys under it, and lines that start with `@` are left alone.

A message is [Unicode MessageFormat 2](https://unicode.org/reports/tr35/tr35-messageFormat.html), or the part of it below.

| In the text | In Blood |
| --- | --- |
| `{$who}` | `who: str` |
| `{$count :integer}` | `count: i64`, with its thousands parted as the language does |
| `{$total}`, with a field `total: Cents` in the struct | `total: Cents`, written by its `Localize` |
| `.match $count` with `0`, `one`, `few`, `many`, `*` | the plural that the language has for the number |
| `.match $status` with `open`, `closed`, or `*` | an enum of yours, whose variants must all be covered |

`.local`, markup, decimals, currencies, dates and ordinals are not there. A date is a value your own type writes, or a
`str` you already have, such as one that blood-web's `Cmds.format_intl` got from the browser.

## In files

`order.fr.msg` and `order.en.msg` hold the same text without the quotes. Blood 0.0.28 cannot read a file while it
compiles, so a small program copies them into `messages.gen.blood`, next to them:

```sh
cd msg && blood run -- ../example            # once
cd msg && blood run -- ../example --watch    # as you write
```

The struct then takes its text from there, and everything else is the same:

```blood
@derive(ichor.Messages)
pub struct Order {
    lang: Lang
    status: Status
    text: OrderText
}
```

`msg` is not in the workspace on purpose: it has to run while the struct it writes does not exist yet. It can go once
Blood can read a file while it compiles.

## What does not compile

- a message that a language does not have, or a language that a page does not have
- a value that only one language takes, or that is misspelt
- `.match` on an enum that leaves out a variant, or names one that does not exist
- a plural that the language does not have, such as `few` in English
- a wrong name or type where the message is used

`./refusals.sh` breaks the example in each of these ways, and checks what Blood says.

## Test it

```sh
cd ichor && blood test
./refusals.sh
cd example && blood run
```

`icu_tests.blood` compares plurals and thousands with ICU 78, for 47 languages. Negative numbers get a plain `-`, where
a few languages have a sign of their own.

A struct holds about 800 messages in two languages before it meets the compiler's limit. Make one per page, which
also compiles faster.

## Thanks

[Parla](https://github.com/parlajs/parla-blood) showed that a deriver can turn messages into an enum and a `t`.
