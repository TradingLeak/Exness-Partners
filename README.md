# Exness Partners — App iOS theo dõi hoa hồng IB

App iOS (SwiftUI, iOS 15+) giúp partner Exness theo dõi hoa hồng theo thời gian thực:
số dư ví, lịch sử hoa hồng, danh sách khách hàng, link partner, rebate — và **popup +
thông báo ngay khi có hoa hồng mới**.

App dùng **API chính thức của Exness Partnership** (`https://my.exnessaffiliates.com/api`),
đăng nhập bằng email/mật khẩu tài khoản Partner Personal Area của bạn.

---

## Tính năng

| Tính năng | Mô tả |
|---|---|
| **Đăng nhập** | Email/mật khẩu Exness Partners → nhận JWT token, lưu trong Keychain |
| **Tổng quan** | Số dư ví Partner (từng ví), hoa hồng hôm nay / 7 ngày / 30 ngày / tổng, biểu đồ cột 30 ngày, thông tin Partner (mã, cấp bậc), hoa hồng gần nhất |
| **Lịch sử hoa hồng** | Lọc 7/30/90 ngày/1 năm, tìm theo client account/UID/quốc gia, phân trang, tổng volume + số lệnh |
| **Khách hàng** | Danh sách client: UID, quốc gia, ngày đăng ký, volume, hoa hồng, trạng thái FTD/FTQ/KYC, sắp xếp theo hoa hồng hoặc mới nhất |
| **Liên kết & Rebate** | Link Partner mặc định (sao chép/chia sẻ), tất cả link, kiểm tra client có thuộc về bạn không, chiến dịch, nhóm rebate, rebate gần đây |
| **Thông báo tức thì** | Polling API theo chu kỳ (30s–5 phút, tùy chỉnh). Khi có hoa hồng mới: **popup ngay trong app** + **local notification** (kể cả khi app chạy nền qua Background Refresh) |
| **Tự refresh token** | Khi JWT hết hạn, app tự đăng nhập lại bằng thông tin đã lưu (nếu bật "Ghi nhớ đăng nhập") |

## API được sử dụng

Base URL: `https://my.exnessaffiliates.com/api` — Header: `Authorization: JWT <token>`

| Endpoint | Mục đích |
|---|---|
| `POST /auth/` (fallback `/v2/auth/`) | Đăng nhập email/mật khẩu → JWT |
| `GET /partner/summary/` | Thông tin Partner (mã, cấp bậc) |
| `GET /wallet/accounts/` | Số dư các ví Partner |
| `GET /reports/rewards/` | Lịch sử hoa hồng đã ghi có (chi tiết từng khoản) |
| `GET /reports/rewards/byday/` | Hoa hồng theo ngày (biểu đồ, tổng 30 ngày) |
| `GET /v2/reports/clients/` | Danh sách khách hàng |
| `GET /partner/default_link/`, `GET /partner/links/` | Link Partner |
| `POST /partner/affiliation/` | Kiểm tra client thuộc về bạn |
| `GET /v2/campaigns/` | Chiến dịch quảng cáo |
| `GET /v2/autorebates/groups/`, `GET /v2/autorebates/` | Nhóm rebate & rebate gần đây |

Tài liệu đầy đủ: https://my.exnessaffiliates.com/api/schema/

## Tải file IPA (build trên GitHub)

### Cách 1: Từ GitHub Release (nhanh nhất)

1. Vào tab **Releases** của repo → chọn bản mới nhất.
2. Tải `ExnessPartners.ipa`.
3. Mở file bằng **GBox** (hoặc Files → Share → GBox) để cài.

### Cách 2: Từ GitHub Actions

1. Vào tab **Actions** → workflow **Build IPA** → **Run workflow** (hoặc chờ build theo tag `v*`).
2. Sau khi build xong (màu xanh), mở run đó → mục **Artifacts** → tải `ExnessPartners-ipa`.
3. Giải nén → được `ExnessPartners.ipa` → cài bằng GBox.

> File IPA được build không ký (unsigned) + ký ad-hoc. GBox/Sideloadly/AltStore đều cài được.
> Nếu bạn có Apple Developer account, có thể mở project bằng Xcode và Archive để ký chính thức.
>
> **Lưu ý (12/2026):** GitHub đang thiếu hụt macOS runner — job build có thể bị hủy sau 15 phút
> chờ mà chưa chạy ("not acquired by Runner"). Workflow `rerun-unacquired.yml` sẽ tự chạy lại
> các job bị hủy vì lý do này; nếu build fail liên tục, hãy **Re-run** job đó hoặc chạy lại
> workflow **Build IPA** sau 15–30 phút.

## Cài đặt & sử dụng

1. Mở app → nhập **email + mật khẩu** tài khoản Exness Partners → bật **"Ghi nhớ đăng nhập"** (để app tự kiểm tra khi chạy nền).
2. Vào **Cài đặt** → **Xin quyền thông báo** → bật **"Bật thông báo khi có hoa hồng"**.
3. Chọn tần suất kiểm tra (khuyến nghị **1 phút**). App sẽ tự kiểm tra định kỳ.
4. Khi có hoa hồng mới: app hiện **popup "💰 Hoa hồng mới! +$X.XX"** ngay lập tức; nếu app đang chạy nền, bạn nhận **thông báo đẩy** trên màn hình khóa.

### Lưu ý về thông báo khi chạy nền

iOS giới hạn app chạy nền. App dùng `BGAppRefreshTask` để kiểm tra hoa hồng khi chạy nền
(hệ thống tự quyết định thời điểm, thường mỗi 15–60 phút). Để nhận thông báo **tức thì nhất**,
hãy để app mở (foreground) — khi đó app kiểm tra đúng theo chu kỳ bạn chọn (30s–5 phút).
Đây là giới hạn của iOS, không phải của app.

## Build trên máy Mac (tùy chọn)

```bash
chmod +x build_ipa.sh
./build_ipa.sh
# -> ExnessPartners.ipa
```

Hoặc mở `ExnessPartners.xcodeproj` bằng Xcode, chọn team ký của bạn, chạy trên iPhone.

> Sau khi thêm/xóa file Swift, chạy lại `python3 tools/generate_project.py` để đồng bộ project.

## Bảo mật

- Mật khẩu + token chỉ lưu trong **Keychain** của iPhone (không lưu trong UserDefaults, không gửi đi nơi khác).
- Mọi request chỉ gửi tới máy chủ chính thức `my.exnessaffiliates.com` qua HTTPS.
- Đăng xuất sẽ xóa toàn bộ thông tin trong Keychain.

## Cấu trúc mã nguồn

```
ExnessPartners/
  ExnessPartners/
    App/          Điểm vào app, vòng đời, background task
    Core/         Models, APIClient, SessionStore, CommissionMonitor,
                  NotificationManager, KeychainHelper, Formatters
    Views/        Login, Dashboard, Lịch sử, Khách hàng, Liên kết, Cài đặt,
                  Popup hoa hồng, Biểu đồ
    Info.plist    Background modes (fetch/processing), BGTask identifier
    Assets.xcassets
  .github/workflows/build-ipa.yml   Build IPA trên GitHub Actions
  tools/generate_project.py         Sinh file .xcodeproj từ cấu trúc thư mục
  build_ipa.sh                      Build IPA trên máy Mac
```

---

*App được xây dựng cho mục đích cá nhân của partner Exness. Exness là thương hiệu của
Exness Group; app này không phải sản phẩm chính thức của Exness.*
