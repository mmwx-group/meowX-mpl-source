/* Based on nsURLParsers.cc from Mozilla
 * -------------------------------------
 * The contents of this file are subject to the Mozilla Public License Version
 * 1.1 (the "License"); you may not use this file except in compliance with
 * the License. You may obtain a copy of the License at
 * http://www.mozilla.org/MPL/
 *
 * Software distributed under the License is distributed on an "AS IS" basis,
 * WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License
 * for the specific language governing rights and limitations under the
 * License.
 *
 * The Original Code is mozilla.org code.
 *
 * The Initial Developer of the Original Code is
 * Netscape Communications Corporation.
 * Portions created by the Initial Developer are Copyright (C) 1998
 * the Initial Developer. All Rights Reserved.
 *
 * Contributor(s):
 *   Darin Fisher (original author)
 *
 * Alternatively, the contents of this file may be used under the terms of
 * either the GNU General Public License Version 2 or later (the "GPL"), or
 * the GNU Lesser General Public License Version 2.1 or later (the "LGPL"),
 * in which case the provisions of the GPL or the LGPL are applicable instead
 * of those above. If you wish to allow use of your version of this file only
 * under the terms of either the GPL or the LGPL, and not to allow others to
 * use your version of this file under the terms of the MPL, indicate your
 * decision by deleting the provisions above and replace them with the notice
 * and other provisions required by the GPL or the LGPL. If you do not delete
 * the provisions above, a recipient may use your version of this file under
 * the terms of any one of the MPL, the GPL or the LGPL.
 *
 * ***** END LICENSE BLOCK ***** */

// Swift translation of url/third_party/mozilla/url_parse.cc in NaiveProxy v154.0.8037.49-5,
// via naiveproxy-go e610e492 internal/url/url_parse.go.

import CrGo

func isPortDigit(_ ch: UInt8) -> Bool { return ch >= UInt8(ascii: "0") && ch <= UInt8(ascii: "9") }

func findNextAuthorityTerminator(_ spec: ByteString, _ startOffset: Int, _ parserMode: ParserMode) -> Int {
    var i = startOffset
    while i < len(spec) {
        if isAuthorityTerminator(spec[i], parserMode) {
            return i
        }
        i += 1
    }
    return len(spec)
}

func parseUserInfo(_ spec: ByteString, _ user: Component, _ username: inout Component, _ password: inout Component) {
    var colonOffset = 0
    while colonOffset < user.Len && spec[user.Begin + colonOffset] != UInt8(ascii: ":") {
        colonOffset += 1
    }
    if colonOffset < user.Len {
        username = Component(user.Begin, colonOffset)
        password = makeRange(user.Begin + colonOffset + 1, user.Begin + user.Len)
    } else {
        username = user
        password.reset()
    }
}

func parseServerInfo(_ spec: ByteString, _ serverInfo: Component, _ hostname: inout Component, _ portNum: inout Component) {
    if serverInfo.Len == 0 {
        hostname.reset()
        portNum.reset()
        return
    }
    var ipv6Terminator = -1
    if spec[serverInfo.Begin] == UInt8(ascii: "[") {
        ipv6Terminator = serverInfo.End()
    }
    var colon = -1
    var i = serverInfo.Begin
    while i < serverInfo.End() {
        switch spec[i] {
        case UInt8(ascii: "]"):
            ipv6Terminator = i
        case UInt8(ascii: ":"):
            colon = i
        default:
            break
        }
        i += 1
    }
    if colon > ipv6Terminator {
        hostname = makeRange(serverInfo.Begin, colon)
        if hostname.Len == 0 {
            hostname.reset()
        }
        portNum = makeRange(colon + 1, serverInfo.End())
    } else {
        hostname = serverInfo
        portNum.reset()
    }
}

public func ParseAuthority(
    _ spec: ByteString, _ auth: Component, _ parserMode: ParserMode,
    _ username: inout Component, _ password: inout Component, _ hostname: inout Component, _ portNum: inout Component
) {
    if auth.Len == 0 {
        username.reset()
        password.reset()
        if parserMode == SpecialURL {
            hostname.reset()
        } else {
            hostname = Component(auth.Begin, 0)
        }
        portNum.reset()
        return
    }
    var i = auth.Begin + auth.Len - 1
    while i > auth.Begin && spec[i] != UInt8(ascii: "@") {
        i -= 1
    }
    if spec[i] == UInt8(ascii: "@") {
        parseUserInfo(spec, Component(auth.Begin, i - auth.Begin), &username, &password)
        parseServerInfo(spec, makeRange(i + 1, auth.Begin + auth.Len), &hostname, &portNum)
    } else {
        username.reset()
        password.reset()
        parseServerInfo(spec, auth, &hostname, &portNum)
    }
}

func findQueryAndRefParts(_ spec: ByteString, _ path: Component) -> (querySeparator: Int, refSeparator: Int) {
    let (pathBegin, pathEnd) = (path.Begin, path.End())
    var refSeparator = strings.IndexByte(spec[pathBegin..<pathEnd], UInt8(ascii: "#"))
    var lenBeforeFragment = pathEnd
    if refSeparator >= 0 {
        refSeparator += pathBegin
        lenBeforeFragment = refSeparator
    }
    var querySeparator = strings.IndexByte(spec[pathBegin..<lenBeforeFragment], UInt8(ascii: "?"))
    if querySeparator >= 0 {
        querySeparator += pathBegin
    }
    return (querySeparator, refSeparator)
}

func parsePath(_ spec: ByteString, _ path: Component, _ filePath: inout Component, _ query: inout Component, _ ref: inout Component) {
    let (querySeparator, refSeparator) = findQueryAndRefParts(spec, path)
    var fileEnd: Int
    var queryEnd: Int
    let pathEnd = path.End()
    if refSeparator >= 0 {
        (fileEnd, queryEnd) = (refSeparator, refSeparator)
        ref = makeRange(refSeparator + 1, pathEnd)
    } else {
        (fileEnd, queryEnd) = (pathEnd, pathEnd)
        ref.reset()
    }
    if querySeparator >= 0 {
        fileEnd = querySeparator
        query = makeRange(querySeparator + 1, queryEnd)
    } else {
        query.reset()
    }
    let pathBegin = path.Begin
    if fileEnd != pathBegin {
        filePath = makeRange(pathBegin, fileEnd)
    } else {
        filePath.reset()
    }
}

func doExtractScheme(_ url: ByteString, _ scheme: inout Component) -> Bool {
    var begin = 0
    while begin < len(url) && shouldTrimFromURL(url[begin]) {
        begin += 1
    }
    if begin == len(url) {
        return false
    }
    var i = begin
    while i < len(url) {
        if url[i] == UInt8(ascii: ":") {
            scheme = makeRange(begin, i)
            return true
        }
        i += 1
    }
    return false
}

func doParseAfterSpecialScheme(_ spec: ByteString, _ afterScheme: Int, _ parsed: inout Parsed) {
    let numSlashes = countConsecutiveSlashesOrBackslashes(spec, afterScheme)
    var afterSlashes = afterScheme + numSlashes
    let endAuth = findNextAuthorityTerminator(spec, afterSlashes, SpecialURL)
    if afterSlashes > endAuth {
        afterSlashes = endAuth
    }
    let authority = makeRange(afterSlashes, endAuth)
    let fullPath = makeRange(endAuth, len(spec))
    ParseAuthority(spec, authority, SpecialURL, &parsed.username, &parsed.password, &parsed.host, &parsed.port)
    parsePath(spec, fullPath, &parsed.path, &parsed.query, &parsed.ref)
}

func doParseStandardURL(_ url: ByteString) -> Parsed {
    var url = url
    let (begin, urlLen) = trimURL(url)
    url = url[..<urlLen]
    var afterScheme: Int
    var parsed = newParsedURL()
    if doExtractScheme(url, &parsed.scheme) {
        afterScheme = parsed.scheme.End() + 1
    } else {
        parsed.scheme.reset()
        afterScheme = begin
    }
    doParseAfterSpecialScheme(url, afterScheme, &parsed)
    return parsed
}

func doParseAfterNonSpecialScheme(_ spec: ByteString, _ afterScheme: Int, _ parsed: inout Parsed) {
    let numSlashes = countConsecutiveSlashes(spec, afterScheme)
    let specLen = len(spec)
    if numSlashes >= 2 {
        parsed.hasOpaquePath = false
        let afterSlashes = afterScheme + 2
        let endAuth = findNextAuthorityTerminator(spec, afterSlashes, NonSpecialURL)
        let authority = makeRange(afterSlashes, endAuth)
        ParseAuthority(spec, authority, NonSpecialURL, &parsed.username, &parsed.password, &parsed.host, &parsed.port)
        let fullPath = makeRange(endAuth, specLen)
        parsePath(spec, fullPath, &parsed.path, &parsed.query, &parsed.ref)
        return
    }
    if numSlashes == 1 {
        parsed.hasOpaquePath = false
    } else {
        parsed.hasOpaquePath = true
    }
    parsed.username.reset()
    parsed.password.reset()
    parsed.host.reset()
    parsed.port.reset()
    parsePath(spec, makeRange(afterScheme, specLen), &parsed.path, &parsed.query, &parsed.ref)
}

func doParseNonSpecialURL(_ url: ByteString) -> Parsed {
    var url = url
    let (_, urlLen) = trimURL(url)
    url = url[..<urlLen]
    var afterScheme: Int
    var parsed = newParsedURL()
    if doExtractScheme(url, &parsed.scheme) {
        afterScheme = parsed.scheme.End() + 1
    } else {
        parsed.scheme.reset()
        afterScheme = 0
    }
    doParseAfterNonSpecialScheme(url, afterScheme, &parsed)
    return parsed
}

func doParsePathURL(_ url: ByteString) -> Parsed {
    let (schemeBegin, urlLen) = trimURL(url)
    if schemeBegin == urlLen {
        return newParsedURL()
    }
    var pathBegin: Int
    var parsed = newParsedURL()
    if doExtractScheme(url[schemeBegin..<urlLen], &parsed.scheme) {
        parsed.scheme.Begin += schemeBegin
        pathBegin = parsed.scheme.End() + 1
    } else {
        parsed.scheme.reset()
        pathBegin = schemeBegin
    }
    if pathBegin == urlLen {
        return parsed
    }
    parsePath(url, makeRange(pathBegin, urlLen), &parsed.path, &parsed.query, &parsed.ref)
    return parsed
}

public func ParsePort(_ spec: ByteString, _ component: Component) -> Int {
    let maxDigits = 5
    if component.IsEmpty() {
        return PortUnspecified
    }
    var digitsComp = Component(component.End(), 0)
    for i in 0..<component.Len {
        if spec[component.Begin + i] != UInt8(ascii: "0") {
            digitsComp = makeRange(component.Begin + i, component.End())
            break
        }
    }
    if digitsComp.Len == 0 {
        return 0
    }
    if digitsComp.Len > maxDigits {
        return PortInvalid
    }
    var digits = [UInt8](repeating: 0, count: maxDigits)
    for i in 0..<digitsComp.Len {
        let ch = spec[digitsComp.Begin + i]
        if !isPortDigit(ch) {
            return PortInvalid
        }
        digits[i] = ch
    }
    let (port, _) = strconv.Atoi(toString(Array(digits[..<digitsComp.Len])))
    if port > 65535 {
        return PortInvalid
    }
    return port
}

func doExtractFileName(_ spec: ByteString, _ path: Component, _ fileName: inout Component) {
    if path.IsEmpty() {
        fileName.reset()
        return
    }
    var fileEnd = path.End()
    var i = path.End() - 1
    while i >= path.Begin {
        if spec[i] == UInt8(ascii: ";") {
            fileEnd = i
        } else if isSlashOrBackslash(spec[i]) {
            fileName = makeRange(i + 1, fileEnd)
            return
        }
        i -= 1
    }
    fileName = makeRange(path.Begin, fileEnd)
}

// Parsed's default constructor invokes Component() for each member.
func newParsedURL() -> Parsed {
    var p = Parsed()
    p.scheme.reset()
    p.username.reset()
    p.password.reset()
    p.host.reset()
    p.port.reset()
    p.path.reset()
    p.query.reset()
    p.ref.reset()
    return p
}

extension Parsed {
    func length() -> Int {
        if ref.IsValid() {
            return ref.End()
        }
        return countCharactersBefore(componentRef, false)
    }

    func countCharactersBefore(_ kind: componentType, _ includeDelimiter: Bool) -> Int {
        let p = self
        if kind == componentScheme {
            return p.scheme.Begin
        }
        var cur = 0
        if p.scheme.IsValid() {
            cur = p.scheme.End() + 1
        }
        if p.username.IsValid() {
            if kind <= componentUsername {
                return p.username.Begin
            }
            cur = p.username.End() + 1
        }
        if p.password.IsValid() {
            if kind <= componentPassword {
                return p.password.Begin
            }
            cur = p.password.End() + 1
        }
        if p.host.IsValid() {
            if kind <= componentHost {
                return p.host.Begin
            }
            cur = p.host.End()
        }
        if p.port.IsValid() {
            if kind < componentPort || kind == componentPort && includeDelimiter {
                return p.port.Begin - 1
            }
            if kind == componentPort {
                return p.port.Begin
            }
            cur = p.port.End()
        }
        if p.path.IsValid() {
            if kind <= componentPath {
                return p.path.Begin
            }
            cur = p.path.End()
        }
        if p.query.IsValid() {
            if kind < componentQuery || kind == componentQuery && includeDelimiter {
                return p.query.Begin - 1
            }
            if kind == componentQuery {
                return p.query.Begin
            }
            cur = p.query.End()
        }
        if p.ref.IsValid() {
            if kind == componentRef && !includeDelimiter {
                return p.ref.Begin
            }
            return p.ref.Begin - 1
        }
        return cur
    }
}

func isAuthorityTerminator(_ ch: UInt8, _ parserMode: ParserMode) -> Bool {
    if parserMode == SpecialURL {
        return isSlashOrBackslash(ch) || ch == UInt8(ascii: "?") || ch == UInt8(ascii: "#")
    }
    return ch == UInt8(ascii: "/") || ch == UInt8(ascii: "?") || ch == UInt8(ascii: "#")
}
