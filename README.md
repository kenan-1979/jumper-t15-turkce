# Jumper T15 ekranları ve Türkçe menü

Jumper T15 için dokuz ekran, Türkçe EdgeTX menüsü ve Türkçe sesli anonslar.

## Ekranlar
| ![Uçak (UCAK)](resimler/ucak.png)<br>**Uçak (UCAK)**<br>Yatışı ve burnu gösteren 3 boyutlu uçak | ![Dron (DRON)](resimler/dron.png)<br>**Dron (DRON)**<br>X quad görünümü, ön pervaneler kırmızı | ![Yapay ufuk (UFUK)](resimler/ufuk.png)<br>**Yapay ufuk (UFUK)**<br>Ufuk çizgisi ve telemetri |
|---|---|---|
| ![Pil (PIL)](resimler/pil.png)<br>**Pil (PIL)**<br>Dron pilinin durumu | ![Sinyal (SINYAL)](resimler/sinyal.png)<br>**Sinyal (SINYAL)**<br>ELRS bağlantı kalitesi, son 2 dakika | ![Eve dönüş (EVE)](resimler/eve.png)<br>**Eve dönüş (EVE)**<br>Kalkış noktasına yön, uzaklık ve son konumun karekodu. GPS ister |
| ![Süre (SURE)](resimler/sure.png)<br>**Süre (SURE)**<br>Gaz açıkken sayan uçuş süresi | ![Çubuklar (CUBUK)](resimler/cubuk.png)<br>**Çubuklar (CUBUK)**<br>Çubuklar ve anahtarlar canlı | ![Oyun (OYUN)](resimler/oyun.png)<br>**Oyun (OYUN)**<br>Uçağı kapılardan geçir. Dron bağlıyken çalışmaz |

## Türkçe menü
| ![Hızlı menü](resimler/menu.png)<br>**Hızlı menü**<br>Türkçe | ![Model ayarları](resimler/model-ayarlari.png)<br>**Model ayarları**<br>Türkçe | ![Ses ayarları](resimler/ses-ayarlari.png)<br>**Ses ayarları**<br>Türkçe |
|---|---|---|

**Resmî EdgeTX sürümü değildir.** EdgeTX veya Jumper ile bağlantısı yoktur. Kullanım sorumluluğu kullanana aittir.

## Sadece normal Jumper T15 içindir
T15 Pro ve T15 H7'ye **yüklemeyin**, işlemcileri farklıdır.

## Kurulum
Kumandayı kabloyla bağlayıp ekranda **USB Storage** seçin.

1. **Yedek alın:** `MODELS` ve `RADIO` klasörlerini bilgisayara kopyalayın. Kumandada resmî EdgeTX 2.12.6 kurulu olsun.
2. **Yazılım:** `yazilim/t15-2.12.6-TR2.bin` dosyasını karttaki `FIRMWARE` klasörüne koyun.
3. **Sesler:** `sesler/SOUNDS` klasörünü kartın en üst seviyesine kopyalayın. Sonunda `SOUNDS/tr/SYSTEM` klasörü oluşmalı. İngilizce sesler silinmez.
4. **Ekranlar (isteğe bağlı):** `ekranlar/WIDGETS` içindeki klasörleri karttaki `WIDGETS` klasörüne kopyalayın.
5. Windows'ta diski çıkarın, kabloyu çekin, kumandayı kapatın.
6. Alttaki yuvarlak T1 ve T2 düğmelerini ortaya itip tutun, POWER'a basın. **Write Firmware**'den `t15-2.12.6-TR2.bin` dosyasını seçin, tekerleğe uzun basın. "Writing complete" yazana kadar kapatmayın.
7. Kumandayı açın: **SYS > Kumanda Kurulumu > Ses dili > Türkçe**.
8. **Pervaneler sökülüyken** bütün kanalları, anahtarları ve failsafe'i kontrol edin.

Geri dönmek için resmî .bin dosyasını aynı yolla yazın. Seslerde İngilizceye dönmek için **Ses dili**'nden İngilizce'yi seçin.

## Türkçe sesler (sesler/)
- 568 anons: sayılar, birimler, kumanda uyarıları, uçuş modları. Yaapu ve INAV eklentilerinin sesleri yoktur.
- Sayılar Türkçe sırayla okunur: "on iki virgül beş volt", "yüzde seksen", "bir dakika otuz saniye". Bunun için yukarıdaki yazılım gerekir, resmî EdgeTX'te Türkçe ses dili yoktur.
- Açılışta kısa bir müzik ve "Hoş geldiniz" çalar.
- Sesler **yapay zekâ ile üretilmiştir** (Supertonic 3 modeli). Açılış müziği bu proje için yapılmıştır.
- "Jiroskop", "ekspo", "flap beş", "buji ısıtma" gibi bazı seyrek kelimelerin söylenişi kusurlu olabilir.

## Yazılım (yazilim/)
- `t15-2.12.6-TR2.bin`: EdgeTX v2.12.6 (d218bfe), Türkçe menü ve Türkçe ses dili. Bir Jumper T15'e kuruldu. Gerçek uçuşta denenmedi.
- SHA-256: `2622dc0cfc1d255449f4584557a30bd20ce20abab10518e48b4bca3f52659fdc`
- `turkce-2.12.6.patch`: kaynak koddaki bütün değişiklikler. `tr.h`: menü metinleri. `tts_tr.cpp`: Türkçe sayı okuma.
- Lisans: GPL v2 (LICENSE-GPL2.txt).

### Derleme
```
git clone -b v2.12.6 --recursive https://github.com/EdgeTX/edgetx.git && cd edgetx
git apply /yol/turkce-2.12.6.patch && mkdir build && cd build
EDGETX_VERSION_TAG=v2.12.6-TR cmake -DPCB=X10 -DPCBREV=T15 -DINTERNAL_MODULE_CRSF=ON -DTRANSLATIONS=TR -DCMAKE_BUILD_TYPE=Release ..
make arm-none-eabi-configure && make -C arm-none-eabi firmware
```
(arm-none-eabi-gcc 14.2.1)

## Ekranlar hakkında (ekranlar/WIDGETS/)
EdgeTX 2.12 ile denendi. Klasörleri SD karttaki WIDGETS klasörüne kopyalayın, ekran ayarlarından tam ekran widget olarak ekleyin. 480x320 ekran içindir, telemetri ELRS/CRSF ve Betaflight'a göredir.

Simülatörde test edildi, **gerçek uçuşta denenmedi**. Pil uyarısına ve eve dönüş okuna tek başına güvenmeyin.
