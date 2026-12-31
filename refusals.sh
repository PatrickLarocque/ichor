#!/bin/sh
# Breaks the example in each way Ichor should catch, and checks what Blood says of it.
cd "$(dirname "$0")" || exit 1
failed=0
refuses() { # what Blood should say, the file, and the change that breaks it
  copy=$(mktemp -d)
  cp -R workspace.blood ichor example "$copy"
  perl -0pi -e "$3" "$copy/example/$2"
  if (cd "$copy/example" && blood check --all-errors 2>&1) | grep -qF -- "$1"; then echo "ok: $1"; else echo "NOT SAID: $1"; failed=1; fi
  rm -r "$copy"
}
refuses '`en` does not have `title`' cart.blood 's/        title = Cart\n//'
refuses '`de` has no messages' shop.blood 's/Fr, En/Fr, En, De/'
refuses '`pay` takes `total` in `fr` and not in `en`' cart.blood 's/Pay \{\$total/Pay {\$totl/'
refuses '`}` is missing at the end' cart.blood 's/Pay \{\$total\}/Pay {\$total/'
refuses 'this language has no `few`' cart.blood 's/one \{\{\{\$count\} item/few {{{\$count} item/'
refuses 'nothing is said when it is `*`' cart.blood 's/ \*   \{\{\{\$count\} items\}\}//'
refuses 'nothing is said when it is `delivered`' messages.gen.blood 's/    delivered  \{\{Livr.*\n//'
refuses '`status` is never `deliverd`' messages.gen.blood 's/    delivered  \{\{Deliv/    deliverd  {{Deliv/'
refuses 'nothing is said when it is `lost`' shop.blood 's/OnItsWay, /OnItsWay, Lost, /'
refuses 'no message takes this value' order.blood 's/lang: Lang/lang: Lang\n    foo: i64/'
refuses 'no impl of `ichor.Localize` for `example.Cents`' shop.blood 's/impl ichor.*\n\}\n//s'
refuses 'expected `i64`, found `example.Cents`' main.blood 's/Items \{ count \}/Items { count: total }/'
refuses 'no variant `Titel`' main.blood 's/\.Title/.Titel/'
refuses 'this call needs `ichor.Page`' main.blood 's/ needs \{ ichor.Page \}//'
exit $failed
