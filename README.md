# lantern-catalog

[Lantern](https://github.com/Bluetwinklez/lantern) uygulamasının imzalı katalogları, duyuruları ve sürüm akışı.

| Yol | İçerik |
| --- | --- |
| [`catalog/`](catalog/) | Kararlı ve test katalogları, imzaları, ikonlar ve bakım araçları ([kılavuz](catalog/README.md)) |
| `.github/workflows/release-feed.yml` | `feed` dalındaki imzalı sürüm akışını üretir |

Kataloğu doğrulamak için (Python 3.11+ ve `cryptography`):

```powershell
python catalog/catalog_tool.py validate --channel stable
```

Özel anahtarlar depoya hiç girmez.
