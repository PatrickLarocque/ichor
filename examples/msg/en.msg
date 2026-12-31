@locale en
---
[cart]
title = Cart
items = .input {$count :integer} .match $count
    0   {{Your cart is empty}}
    one {{{$count} item}}
    *   {{{$count} items}}
pay = Pay {$total :example.Cents}

[order]
title = Your order
thanks = Thank you, {$name}!
terms = "Standard" is $5 \\ \{free\} over $50

# Where the parcel is.
status = .input {$status :example.Status} .match $status
    packing    {{We are packing your order}}
    on-its-way {{Your order is on its way}}
    delivered  {{Delivered}}
