# MeowX — source code of MPL-licensed files

MeowX includes the two files below, which are covered by the Mozilla Public License. They are published here to meet its source code requirement.

| File | Origin | License |
| --- | --- | --- |
| `url_parse.swift` | Swift translation of Chromium's `url/third_party/mozilla/url_parse.cc` (based on `nsURLParsers.cc` from Mozilla) | [MPL 1.1](https://www.mozilla.org/MPL/1.1/) (used under the MPL option of its MPL 1.1 / GPL 2.0 / LGPL 2.1 tri-license), with BSD-3-Clause parts, see `LICENSE-url_parse.txt` |
| `effective_tld_names_dafsa.swift` | The [Public Suffix List](https://publicsuffix.org/list/), compiled to a DAFSA by Chromium's build and embedded as a Swift byte array | [MPL 2.0](https://www.mozilla.org/MPL/2.0/); Chromium's build tooling: `LICENSE-chromium.txt` |

Both are taken from NaiveProxy v154.0.8037.49-5 via naiveproxy-go e610e492. The editable form of the Public Suffix List is <https://publicsuffix.org/list/public_suffix_list.dat>.

## Changes

- `url_parse.swift`: translated from C++ (via Go) to Swift, no intended change in behavior. Added to MeowX on 2026-12-22.
- `effective_tld_names_dafsa.swift`: the compiled data converted to a Swift byte array, bytes unchanged. Added to MeowX on 2026-12-22.

MeowX 使用了以上两个按 MPL 许可的文件，这里按许可证要求提供它们的源代码。
