#!/usr/bin/env bash
# ------------------------------------------------------------------------------
# ci-tracer GitHub kurulumu (tek seferlik, tekrar çalıştırılabilir)
#
# Yaptıkları:
#   1. Yer tutucuları (kullanıcı adları) doldurur, ilk commit'i atar
#   2. Public repoyu oluşturur ve push eder
#   3. Ortağını davet eder (kişisel hesapta collaborator, organizasyonda üye)
#   4. Repo ayarları: squash merge, merge sonrası branch silme, konu etiketleri
#   5. Label'lar ve M0–M4 milestone'ları
#   6. Faz 0 issue'ları (sahipleri atanmış olarak)
#   7. main için branch koruması (PR + 1 onay + yeşil CI)
#   8. (İsteğe bağlı) GitHub Projects panosu
#
# Gerekenler: git, gh (https://cli.github.com), `gh auth login` yapılmış olmalı.
#
# Kullanım (repo kök dizininden):
#   OWNER=ci-tracer-dev USER_A=ali USER_B=ayse ./scripts/setup-github.sh
#
#   OWNER  : repoyu barındıracak hesap. Önerilen: ikinizin ortak sahibi olduğu
#            ücretsiz bir GitHub organizasyonu. Kendi kullanıcı adın da olabilir.
#   USER_A : Kişi A'nın (sistem) GitHub kullanıcı adı
#   USER_B : Kişi B'nin (ML) GitHub kullanıcı adı
#   REPO   : (isteğe bağlı) repo adı, varsayılan ci-tracer
# ------------------------------------------------------------------------------
set -euo pipefail

OWNER="${OWNER:?OWNER gerekli (organizasyon ya da kullanıcı adı)}"
USER_A="${USER_A:?USER_A gerekli (Kişi A GitHub kullanıcı adı)}"
USER_B="${USER_B:?USER_B gerekli (Kişi B GitHub kullanıcı adı)}"
REPO="${REPO:-ci-tracer}"
R="$OWNER/$REPO"

say()  { printf '\n\033[1m▶ %s\033[0m\n' "$*"; }
ok()   { printf '  ✓ %s\n' "$*"; }
warn() { printf '  ! %s\n' "$*" >&2; }

# ---------------------------------------------------------------- 0. Ön kontrol
say "Ön kontrol"
command -v gh  >/dev/null || { echo "gh yok: https://cli.github.com"; exit 1; }
command -v git >/dev/null || { echo "git yok"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "Önce: gh auth login"; exit 1; }
[ -f pyproject.toml ] && [ -d .github ] || { echo "Betiği repo kök dizininden çalıştır."; exit 1; }

ME="$(gh api user --jq .login)"
OWNER_TYPE="$(gh api "users/$OWNER" --jq .type 2>/dev/null || true)"
case "$OWNER_TYPE" in
  User)
    [ "$OWNER" = "$ME" ] || { echo "Kişisel hesapta repo sadece kendi adına açılır ($ME)."; exit 1; } ;;
  Organization) ;;
  *) echo "'$OWNER' bulunamadı. Organizasyonu önce github.com/organizations/plan adresinden aç."; exit 1 ;;
esac
if [ "$ME" = "$USER_A" ]; then PARTNER="$USER_B"
elif [ "$ME" = "$USER_B" ]; then PARTNER="$USER_A"
else echo "Giriş yapan hesap ($ME) USER_A ya da USER_B değil."; exit 1; fi
ok "Giriş: $ME · Sahip: $OWNER ($OWNER_TYPE) · Ortak: $PARTNER"

# ---------------------------------------------------------------- 1. Yer tutucular + ilk commit
say "Yer tutucular ve ilk commit"
perl -pi -e "s/\@USER_A\b/\@$USER_A/g; s/\@USER_B\b/\@$USER_B/g" .github/CODEOWNERS
perl -pi -e "s/USER_A_NAME/$USER_A/g; s/USER_B_NAME/$USER_B/g" pyproject.toml
perl -pi -e "s#<owner>#$OWNER#g" README.md
ok "CODEOWNERS, pyproject.toml, README.md güncellendi"

if [ ! -d .git ]; then
  git init -q -b main
  git add -A
  git commit -q -m "chore: initial project skeleton"
  ok "Git deposu oluşturuldu"
else
  ok "Git deposu zaten var"
fi

# ---------------------------------------------------------------- 2. Repo
say "Repo: $R"
if gh repo view "$R" >/dev/null 2>&1; then
  ok "Repo zaten var"
else
  gh repo create "$R" --public --source=. --remote=origin --push \
    --description "Finds and fixes failing tests with a recorded, replayable AI agent that runs on a small local model."
  ok "Repo oluşturuldu ve push edildi"
fi

# ---------------------------------------------------------------- 3. Ortağı davet et
say "Ortak: $PARTNER"
if [ "$OWNER_TYPE" = "Organization" ]; then
  if gh api -X PUT "orgs/$OWNER/memberships/$PARTNER" -f role=admin >/dev/null 2>&1; then
    ok "$PARTNER organizasyona admin olarak davet edildi (e-postasından kabul etmeli)"
  else
    warn "Organizasyon daveti başarısız. github.com/orgs/$OWNER/people adresinden elle davet et."
  fi
else
  if gh api -X PUT "repos/$R/collaborators/$PARTNER" >/dev/null 2>&1; then
    ok "$PARTNER collaborator olarak davet edildi (e-postasından kabul etmeli)"
  else
    warn "Davet başarısız. github.com/$R/settings/access adresinden elle davet et."
  fi
fi

# ---------------------------------------------------------------- 4. Repo ayarları
say "Repo ayarları"
gh repo edit "$R" \
  --enable-issues --enable-projects --enable-wiki=false \
  --enable-squash-merge --enable-merge-commit=false --enable-rebase-merge=false \
  --delete-branch-on-merge \
  --add-topic python --add-topic pytest --add-topic ai-agents --add-topic llm \
  --add-topic knowledge-distillation --add-topic developer-tools >/dev/null
ok "Sadece squash merge, merge sonrası branch silme, konu etiketleri"

# ---------------------------------------------------------------- 5. Label ve milestone
say "Label'lar"
label() { gh label create "$1" --repo "$R" --color "$2" --description "$3" --force >/dev/null; ok "$1"; }
label "owner:A"    "1f6feb" "Kişi A: sistem (sandbox, recorder, replay, kabuklar, viewer)"
label "owner:B"    "8250df" "Kişi B: ML (fabrika, ajan, eğitim, değerlendirme)"
label "ortak"      "d4a72c" "İkisinin birlikte yaptığı iş"
label "faz:0"      "c5def5" "Faz 0: temel"
label "faz:1"      "c5def5" "Faz 1: hata fabrikası + sandbox"
label "faz:2"      "c5def5" "Faz 2: ajan + kayıt"
label "faz:3"      "c5def5" "Faz 3: damıtma + replay"
label "faz:4"      "c5def5" "Faz 4: yayın"
label "sözleşme"   "d93f0b" "Paylaşılan bir sözleşmeyi değiştirir (şema, arayüz)"
label "run-docker" "0e8a16" "PR'da Docker entegrasyon testlerini de çalıştır"

say "Milestone'lar"
EXISTING_MS="$(gh api "repos/$R/milestones?state=all&per_page=100" --jq '.[].title')"
milestone() {
  if grep -Fxq "$1" <<<"$EXISTING_MS"; then ok "$1 (var)"; return; fi
  gh api "repos/$R/milestones" -f title="$1" -f description="$2" >/dev/null
  ok "$1"
}
milestone "M0 · Temel"            "Repo, CI, şemalar, types.py, stub'lar, ADR-001..004. Bitti: iki bilgisayarda da uv sync && uv run pytest yeşil."
milestone "M1 · Hata fabrikası"   "En az 20 repodan en az 1.000 doğrulanmış vaka; sandbox her vakayı çalıştırıyor; bug_patch kırıyor, fix_patch geçiriyor."
milestone "M2 · Ajan + kayıt"     "ci-tracer run öğretmen modelle çalışıyor; her çalışma geçerli trace yazıyor; öğretmenin val düzeltme oranı ölçüldü."
milestone "M3 · Damıtma + replay" "Trace'lerin %100'ü birebir replay ediliyor; hata küçültme çalışıyor; küçük model eğitildi, test split'inde öğretmenle karşılaştırıldı."
milestone "M4 · Yayın v0.1"       "PyPI, pytest eklentisi, git hook, GitHub Action, Trace Viewer + demo, model HF Hub/Ollama'da, README benchmark tablosu."

# ---------------------------------------------------------------- 6. Faz 0 issue'ları
say "Faz 0 issue'ları"
EXISTING_ISSUES="$(gh issue list --repo "$R" --state all --limit 500 --json title --jq '.[].title')"
issue() { # issue <başlık> <label'lar> <atananlar> ; gövde stdin'den
  local title="$1" labels="$2" assignees="$3" body
  body="$(cat)"
  if grep -Fxq "$title" <<<"$EXISTING_ISSUES"; then ok "$title (var)"; return; fi
  if ! gh issue create --repo "$R" --title "$title" --body "$body" --label "$labels" \
        --milestone "M0 · Temel" --assignee "$assignees" >/dev/null 2>&1; then
    # Davet henüz kabul edilmediyse atama başarısız olur: atamasız oluştur.
    gh issue create --repo "$R" --title "$title" --body "$body" --label "$labels" \
      --milestone "M0 · Temel" >/dev/null
    warn "$title: atama yapılamadı (davet kabul edilince elle ata)"
    return
  fi
  ok "$title"
}

issue "Kurulumu doğrula: klonla, testleri çalıştır, ilk PR'ı aç" "ortak,faz:0" "$USER_A,$USER_B" <<'EOF'
## Amaç
İkinizin de geliştirme ortamının çalıştığını ve PR akışının (koruma + CI + inceleme) işlediğini görmek.

## Bitti tanımı
- [ ] İkiniz de: `git clone`, `uv sync`, `uv run pre-commit install`, `uv run pytest` yeşil
- [ ] İkiniz de küçük bir PR açtınız (ör. README'ye "Maintainers" bölümü) ve diğeriniz onayladı
- [ ] `main`'e doğrudan push'un reddedildiğini gördünüz
EOF

issue "types.py: ortak veri tipleri (pydantic)" "ortak,faz:0" "$USER_A,$USER_B" <<'EOF'
## Amaç
A ile B arasındaki bütün veri alışverişi bu tiplerle olur. Önce bunlar, sonra stub'lar.

## Bitti tanımı
- [ ] `src/ci_tracer/types.py`: `Case`, `TestResult`, `PatchResult`, `SearchHit`, `Message`, `ToolSpec`, `LLMResponse`, `RunMeta`, `AgentResult`, `ModelConfig`
- [ ] Hepsi pydantic v2 modeli, `mypy --strict` temiz
- [ ] Her tip için en az bir oluşturma/serileştirme testi

Kaynak: Ortak doküman, "A ve B arasındaki arayüzler" bölümü.
EOF

issue "schema/trace-v1.json ve contract testi" "owner:A,faz:0" "$USER_A" <<'EOF'
## Amaç
Trace formatını makinece doğrulanabilir hale getirmek. B bu dosyaya göre veri okur.

## Bitti tanımı
- [ ] `schema/trace-v1.json` (JSON Schema 2020-12): `run_start`, `llm_call`, `tool_call`, `run_end` olayları
- [ ] `tests/contract/fixtures/sample_trace.jsonl` (en az 4 satır)
- [ ] `tests/contract/test_trace_schema.py` örneği doğruluyor, bozuk bir örneği reddediyor
- [ ] B şemayı inceledi ve onayladı

Kaynak: Ortak doküman, "Trace formatı v1" bölümü.
EOF

issue "Arayüz stub'ları: Sandbox, Recorder, load_trace, make_toolset" "owner:A,faz:0" "$USER_A" <<'EOF'
## Amaç
B'nin gerçek sandbox'ı beklemeden kod yazabilmesi.

## Bitti tanımı
- [ ] İmzalar Ortak dokümandaki gibi, gövdeler `NotImplementedError`
- [ ] `mypy --strict` temiz

Bağımlılık: types.py issue'su.
EOF

issue "FakeSandbox (B için)" "owner:A,faz:0" "$USER_A" <<'EOF'
## Amaç
B'nin ajan döngüsünü Docker olmadan test edebilmesi.

## Bitti tanımı
- [ ] Dosyaları bellekte tutar; `read_file`, `list_files`, `search`, `apply_patch` çalışır
- [ ] `run_tests` önceden verilen sonuç listesini sırayla döner
- [ ] `apply_patch` test dosyalarına dokunan diff'i reddeder (gerçek sandbox'la aynı kural)
- [ ] Unit testleri var
EOF

issue "cli.py iskeleti (Typer): --version, init, run" "owner:A,faz:0" "$USER_A" <<'EOF'
## Bitti tanımı
- [ ] `pyproject.toml`'a `typer` bağımlılığı ve `[project.scripts] ci-tracer = "ci_tracer.cli:app"`
- [ ] `ci-tracer --version` çalışıyor (testli)
- [ ] `init` ve `run` komutları var (şimdilik stub)
EOF

issue "config.py: [tool.ci-tracer] ayarları" "owner:A,faz:0" "$USER_A" <<'EOF'
## Bitti tanımı
- [ ] pydantic modeli: `test_command`, `max_steps`, `auto_apply`, `sandbox`, `trace_dir`, `model.provider/name/base_url`
- [ ] `pyproject.toml`'dan okur (`tomllib`), alan yoksa varsayılanlar
- [ ] API anahtarı sadece `CI_TRACER_API_KEY` ortam değişkeninden
- [ ] Hatalı ayarda anlaşılır hata mesajı (testli)

Kaynak: Kişi A dokümanı, Faz 0.
EOF

issue "ADR-001: tek dil Python" "owner:A,faz:0" "$USER_A" <<'EOF'
`docs/adr/001-single-language-python.md` dosyasını şablondan yaz: neden Go/Rust değil (pip paketi, pytest eklentisi, iki kişilik ekipte tek dağıtım).
EOF

issue "ADR-002: trace formatı JSONL + JSON Schema" "owner:A,faz:0" "$USER_A" <<'EOF'
`docs/adr/002-trace-format.md`: neden JSONL (satır satır akış, çökme sonrası okunabilirlik), sürümleme kuralları, redaction'ın Recorder içinde yapılması.
EOF

issue "schema/case-v1.json, contract testi ve örnek vakalar" "owner:B,faz:0" "$USER_B" <<'EOF'
## Amaç
Vaka formatını makinece doğrulanabilir hale getirmek. A'nın sandbox'ı bu formatı okur.

## Bitti tanımı
- [ ] `schema/case-v1.json`
- [ ] `tests/contract/fixtures/sample_cases.jsonl` (3 vaka)
- [ ] `tests/contract/test_case_schema.py`
- [ ] A şemayı inceledi ve onayladı

Kaynak: Ortak doküman, "Vaka (case) formatı" bölümü.
EOF

issue "llm.py stub ve FakeLLM (A için)" "owner:B,faz:0" "$USER_B" <<'EOF'
## Bitti tanımı
- [ ] `LLMClient` Protocol ve `make_client(cfg)` imzası
- [ ] `FakeLLM`: verilen cevap listesini sırayla döner, araç çağrısı içerebilir
- [ ] Unit testleri var
EOF

issue "NVIDIA API anahtarları ve ilk deneme çağrısı" "owner:B,faz:0" "$USER_B" <<'EOF'
## Bitti tanımı
- [ ] İkiniz de build.nvidia.com'da hesap açtınız, anahtarlar `.env`'de (commit edilmedi!)
- [ ] Deneme betiği `openai` SDK ile tek çağrı yaptı
- [ ] Araç çağırmayı destekleyen aday modeller ve kalan kredi miktarı bu issue'ya yorum olarak yazıldı
EOF

issue "factory/repos.yaml: 25–30 aday repo" "owner:B,faz:0" "$USER_B" <<'EOF'
## Kriterler
Saf Python, pytest, tüm testler < 60 sn, ≥ 100 test, MIT/BSD/Apache, tek komutla kurulum.

## Bitti tanımı
- [ ] Her repo için: `name`, `url`, `commit`, `install_cmd`, `test_cmd`, `python_version`, ölçülen test süresi
- [ ] `test` split'ine gidecek repolar şimdiden seçildi ve işaretlendi
EOF

issue "ADR-003: v0.1 kapsamı Python + pytest" "owner:B,faz:0" "$USER_B" <<'EOF'
`docs/adr/003-scope-python-pytest.md`: neden sadece Python + pytest, kapsam dışı olanlar, v0.2'de ne genişleyebilir.
EOF

issue "ADR-004: öğretmen ve öğrenci model seçimi" "owner:B,faz:0" "$USER_B" <<'EOF'
`docs/adr/004-models.md`: seçilen iki model, lisansları (çıktılarla eğitime izin veriyor mu?), linkleri, araç çağırma desteği, alternatifler.
EOF

# ---------------------------------------------------------------- 7. Branch koruması
say "main branch koruması"
if gh api -X PUT "repos/$R/branches/main/protection" --input - >/dev/null <<'EOF'
{
  "required_status_checks": { "strict": true, "contexts": ["ci-ok"] },
  "enforce_admins": false,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1,
    "dismiss_stale_reviews": true,
    "require_code_owner_reviews": false
  },
  "required_conversation_resolution": true,
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
EOF
then ok "PR zorunlu, 1 onay, ci-ok yeşil olmalı, force push yok"
else warn "Branch koruması ayarlanamadı. github.com/$R/settings/branches adresinden elle ayarla."
fi

# ---------------------------------------------------------------- 8. Projects panosu (isteğe bağlı)
say "Projects panosu (isteğe bağlı)"
PROJ_TITLE="ci-tracer yol haritası"
if gh project list --owner "$OWNER" --format json --jq '.projects[].title' 2>/dev/null | grep -Fxq "$PROJ_TITLE"; then
  ok "Pano zaten var"
elif PROJ="$(gh project create --owner "$OWNER" --title "$PROJ_TITLE" --format json --jq .number 2>/dev/null)"; then
  gh project link "$PROJ" --owner "$OWNER" --repo "$R" >/dev/null 2>&1 || true
  ok "Pano oluşturuldu (#$PROJ). Issue'ları panoya web arayüzünden ekleyebilirsin."
else
  warn "Atlandı: gh'nin 'project' yetkisi yok. İstersen: gh auth refresh -s project ve betiği tekrar çalıştır."
fi

say "Bitti: https://github.com/$R"
echo "  Sıradaki: $PARTNER daveti kabul etsin, sonra ikiniz de 'Kurulumu doğrula' issue'suyla başlayın."
