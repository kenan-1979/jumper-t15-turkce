# Jumper T15 ekranları ve Türkçe menü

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

## Yazılım (yazilim/)
- EdgeTX v2.12.6 (d218bfe) için Türkçe menü. Sesli anonslar İngilizcedir.
- `t15-2.12.6-TR.bin`: hazır yazılım. Bir Jumper T15'e kuruldu, açıldı ve menüler Türkçe geldi. Gerçek uçuşta denenmedi.
- SHA-256: `3365cc75b1f19c9a41bdc02041374ab560a06994df6f560c1fc9ff55eaddb131`
- `turkce-2.12.6.patch`: kaynak koddaki bütün değişiklikler. `tr.h`: Türkçe metinler.
- Lisans: GPL v2 (LICENSE-GPL2.txt).

### Kurulum
1. Modellerinizi ve RADIO klasörünü yedekleyin. Önce resmî 2.12.6'yı kurun.
2. `t15-2.12.6-TR.bin` dosyasını SD karttaki FIRMWARE klasörüne koyun.
3. Kumanda kapalıyken T1 ve T2'yi ortaya itip POWER'a basın, Write Firmware ile dosyayı yazın.
4. **Pervaneler sökülüyken** bütün kanalları, anahtarları ve failsafe'i kontrol edin.

Geri dönmek için resmî .bin dosyasını aynı yolla yazın.

### Derleme
```
git clone -b v2.12.6 --recursive https://github.com/EdgeTX/edgetx.git && cd edgetx
git apply turkce-2.12.6.patch && mkdir build && cd build
EDGETX_VERSION_TAG=v2.12.6-TR cmake -DPCB=X10 -DPCBREV=T15 -DINTERNAL_MODULE_CRSF=ON -DTRANSLATIONS=TR -DCMAKE_BUILD_TYPE=Release ..
make arm-none-eabi-configure && make -C arm-none-eabi firmware
```
(arm-none-eabi-gcc 14.2.1)

## Ekranları kurma (ekranlar/WIDGETS/)
EdgeTX 2.12 ile denendi. Klasörleri SD karttaki WIDGETS klasörüne kopyalayın, ekran ayarlarından tam ekran widget olarak ekleyin. 480x320 ekran içindir, telemetri ELRS/CRSF ve Betaflight'a göredir.

Simülatörde test edildi, **gerçek uçuşta denenmedi**. Pil uyarısına ve eve dönüş okuna tek başına güvenmeyin.
