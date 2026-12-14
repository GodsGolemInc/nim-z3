# nim-z3

Z3 の C API を、線形算術の範囲に絞って最小限・安全に包んだ Nim ラッパー。

## 責務

- Z3 のコンテキスト・solver・model のライフサイクル管理（`=destroy` による確実な解放）。
- Bool・Int・Real ソートの定数・リテラル、線形算術（`+` `-` `*` `div`）、比較
  （`<` `<=` `>` `>=` `mkEq`）、論理結合子（`mkAnd` `mkOr` `mkNot` `mkImplies`
  `mkIte`）。`div` は Z3 の SMT-LIB2 Ints 理論どおり（正の除数では切り下げ）
  ―― 両辺が非負なら Nim 自身の `div`（切り捨て）と一致する。負の数での
  一致は確かめていない（このパッケージの呼び出し側は金額なので非負）。
- Real の除算 `/` と `mkToReal`（Int から Real へ）。変数どうしの積・商は
  Z3 の非線形実数算術（nlsat）が決定する（完全だが遅くなりうる）。`x / 0` は
  Z3 が未解釈のままにするので、成り立つ性質は `x / 0` がどんな値でも成り立つもの。
- 配列の読み取り: `arraySort(domain, range)` と `mkSelect(arr, index)`。列の中身を
  「同じ添字は同じ値」だけを仮定した定数として表すため。書き込み（`Z3_mk_store`）は包まない
  ―― 書き込む使い手がまだいない。
- String ソート (`stringSort`) と文字列リテラル `mkStringLit` (バイトをそのまま文字にし、
  エスケープを解かない)。文字列は等号だけを包み、列の操作は包まない。
- `mkToInt` (Real から Int への切り下げ、SMT-LIB2 の `to_int`)。
- SMT-LIB2 の読み書き: `toSmtLib2` (solver の assertion をベンチマークの文字列に。Python の
  `Solver.to_smt2()` と同じ組み立て) と `fromSmtLib2` (文字列の assertion を solver に足す。
  読めなければ `Z3Error`、符号 4)。
- モデルの定数の一覧 `constants()` (名前の順の (名前, 値))、`evalString`。
- `assertAndTrack` による名札付き assertion と、unsat のときの unsat core
  （名札の一覧）。
- `check()`（sat / unsat / unknown）と、unknown のときの理由文字列。
- Z3 が報告するエラーを `Z3Error` 例外として伝播（Z3 の既定の致命的ハンドラ
  ―― 未対応のまま使うとプロセスを `exit()` させる ―― を無効化した上で）。

**責務の外**: 量化子、最適化（`Z3_optimize`）、文字列の列の操作（連結・長さなど）。
必要になったら別途検討する。

## 依存

- Z3 5.1.0 以上（2026-11-22 に 5.3.3 で `nimble test` の 92 件が通った。Homebrew: `/opt/homebrew/lib/libz3.dylib`）。ライセンスは MIT
  （`/opt/homebrew/opt/z3/LICENSE.txt` で確認済み）。このパッケージ自体は Apache-2.0
  ―― `LICENSE` を参照。
  - リンクした Z3 の版は `z3Version()`（`"5.1.0"` の形。`z3 --version` と同じ桁）で取れる。判定にどの版を使ったかを記録に残すため
- [`nim-vendor-lib`](../nim-vendor-lib)（`systemDynlib()` で dylib パスを解決）。

## 使い方

```nim
import nim_z3

let ctx = newZ3Context()
let x = ctx.mkConst("x", ctx.intSort)
let s = ctx.newSolver()

s.assert(x > ctx.mkIntLit(0))
s.assert(x < ctx.mkIntLit(10))

case s.check()
of csSat:
  let m = s.getModel()
  echo "x = ", m.evalInt(x)
of csUnsat:
  echo "unsat"
of csUnknown:
  echo "unknown: ", s.reasonUnknown()
```

unsat core（名札付き assertion のうち、矛盾に必要だった集合）:

```nim
s.assertAndTrack(x > ctx.mkIntLit(10), "x-gt-10")
s.assertAndTrack(x < ctx.mkIntLit(0), "x-lt-0")
discard s.check() # csUnsat
echo s.unsatCore() # @["x-gt-10", "x-lt-0"]
```

## 注意点（テストで確かめたこと）

- `Term` は Nim の型としてソート情報を持たない。`checkError` は Z3 が実際に
  エラーコードを返した場合だけ `Z3Error` にする ―― Z3 5.1.0 の C API は
  Bool と Int を混ぜた `Z3_mk_lt`/`Z3_mk_eq` をエラーにしない（実測）。
  `Z3_mk_and`/`Z3_mk_or`/`Z3_mk_not`/`Z3_mk_implies` は非 Bool 引数を
  `Z3_EXCEPTION` として拒否する。詳細は `src/z3/terms.nim` のコメント。
- `unknown` を再現性のあるテストにするため、ウォールクロックのタイムアウト
  ではなく `rlimit`（resource limit）を極小値にしている
  （`Solver.setResourceLimit`）。

## 品質関門の状態（2026-10-01 時点）

- 試験: `nimble test`（22件）全件合格、コンパイラ警告 0。
- 変異検査: killed=24 survived=27 timeout=0, score 47.06%。生き残りは2種類に分かれる:
  - **デストラクタ・参照カウント側の変異**（`context.nim`/`model.nim`/
    `solver.nim` の `=destroy`・`incRef`・`decRef`）—— 短命な試験プロセス
    内ではリーク検出なしに観測できない。
  - **`checkError` の8箇所**（`+` `-` `*` `<` `<=` `>` `>=` `mkEq`）——
    Z3 5.1.0 は Bool/Int/Real をこの8つの操作でどう組み合わせてもエラーに
    しないことを実測で確認済み（`src/z3/terms.nim` のコメント）。この
    パッケージが公開する3ソートの組み合わせでは、今のところ本物のエラー
    経路を作れない。`checkError` 自体は削除していない —— 将来 Z3 が
    厳格化したときのためのもので、削除すれば保証を1つ失う。

## TODO

- Future: SMT-LIB2 文字列からの assertion 読み込み（`Z3_parse_smtlib2_string`）。
  今回は使う側（nim-verify）が Nim 側で式を組み立てるので不要。
