# Kamera bölümünün modelleri

| Dosya | Model | Lisans |
|---|---|---|
| `mentality_fit/android/app/src/main/assets/tabak.onnx` | [food-segmentation-mobilenet](https://huggingface.co/mawiie/food-segmentation-mobilenet), FoodSeg103 sınıfları. Ağırlıklar yarım duyarlıkla (fp16) saklanacak şekilde değiştirildi. | MIT (model sayfasında belirtilen) |
| `model/turk-yemekleri.onnx.gz` | [TurkishFoods-25](https://huggingface.co/prithivMLmods/TurkishFoods-25). VitaFit, softmax çıkışlı ONNX biçimine çevirip UINT8 ile küçülttü; burada yalnızca gzip ile sıkıştırıldı. | [Apache 2.0](LICENSE-APACHE.txt) |

Modellerin ONNX hali [VitaFit](https://github.com/Adaptorium/VitaFit) projesinden alındı.

`turk-yemekleri.onnx.gz` APK'nın içinde değildir. Uygulama, Kamera bölümünde "İndir" denince bu dosyayı `main` dalından indirir ve SHA-256 özetini denetler. Dosya değişirse `TanimaBridge.kt` içindeki özet ve boyut da değişmelidir.
