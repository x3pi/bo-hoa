#!/usr/bin/env bash
# Tạo link bó hoa. Lời nhắn được mã hóa bằng ngày mở: mở sai ngày thì không đọc được.
#   ./tao-link.sh                                    hỏi lần lượt lời nhắn, ngày, chủ đề, sinh vật
#   ./tao-link.sh "Chúc mẹ vui nhé" 2026-12-20       chỉ mở được đúng ngày 20/12/2026
#   ./tao-link.sh "Chúc mẹ vui nhé" nay              chỉ mở được trong hôm nay
#   ./tao-link.sh "Chúc mẹ vui nhé" khong tet chim   ngày nào cũng mở được, chủ đề Tết, có chim
# Chủ đề:   macdinh | sn (sinh nhật) | tim (tình yêu) | tet | dem | tuyet
# Sinh vật: mix (bướm và ong) | buom | ong | chim | domdom (đom đóm) | khong
# Đặt trang trên web riêng: BASE_URL=https://ten-mien/ ./tao-link.sh ...
# Ngày tính theo giờ máy của người mở.
BASE_URL="${BASE_URL:-https://x3pi.com/bo-hoa/}"

msg="$1"; when="$2"; theme="$3"; cr="$4"
if [ -z "$msg" ]; then read -r -p "Nhập lời nhắn: " msg; fi
if [ -z "${msg//[[:space:]]/}" ]; then echo "Lời nhắn đang trống." >&2; exit 1; fi
if [ "${#msg}" -gt 240 ]; then echo "Lời nhắn dài ${#msg} ký tự, trang chỉ hiện 240 ký tự đầu." >&2; fi
if [ -z "$when" ]; then read -r -p "Ngày mở (YYYY-MM-DD, 'nay', hoặc Enter = ngày nào cũng mở được): " when; fi

if [ -z "$3" ] && [ -z "$4" ] && [ -t 0 ]; then
  echo "Chủ đề nền: 1) mặc định  2) sinh nhật  3) tình yêu  4) Tết  5) đêm  6) tuyết"
  read -r -p "Chọn chủ đề (Enter = mặc định): " t
  case "$t" in 2) theme=sn ;; 3) theme=tim ;; 4) theme=tet ;; 5) theme=dem ;; 6) theme=tuyet ;; *) theme="" ;; esac
  echo "Sinh vật bay: 1) bướm và ong  2) bướm  3) ong  4) chim  5) đom đóm  6) không có"
  read -r -p "Chọn sinh vật (Enter = theo chủ đề): " c
  case "$c" in 1) cr=mix ;; 2) cr=buom ;; 3) cr=ong ;; 4) cr=chim ;; 5) cr=domdom ;; 6) cr=khong ;; *) cr="" ;; esac
fi
[ "$theme" = "macdinh" ] && theme=""
case "$theme" in ""|sn|tim|tet|dem|tuyet) ;; *) echo "Chủ đề không hợp lệ: $theme" >&2; exit 1 ;; esac
case "$cr" in ""|mix|buom|ong|chim|domdom|khong) ;; *) echo "Sinh vật không hợp lệ: $cr" >&2; exit 1 ;; esac
header=""; [ -n "$theme$cr" ] && header="#$theme,$cr#"

case "$when" in
  ""|khong|không) key="00000000"; label="ngày nào cũng mở được" ;;
  nay|today) key=$(date +%Y%m%d); label="chỉ mở được ngày $(date +%d/%m/%Y)" ;;
  *)
    key=$(date -d "$when" +%Y%m%d 2>/dev/null || date -j -f %Y-%m-%d "$when" +%Y%m%d 2>/dev/null)
    if [ -z "$key" ]; then echo "Ngày không hợp lệ: $when (dùng dạng YYYY-MM-DD)." >&2; exit 1; fi
    label="chỉ mở được ngày ${key:6:2}/${key:4:2}/${key:0:4}" ;;
esac

# trộn từng byte của "OK~lời nhắn" với khóa ngày, rồi base64 (+ thành -1, / thành -2, bỏ =)
bytes=($(printf '%s' "OK~$header$msg" | od -An -v -tu1))
out=""; i=0
for b in "${bytes[@]}"; do
  printf -v c '%d' "'${key:$((i % 8)):1}"
  x=$(( b ^ ((c * 31 + i * 7) & 255) ))
  printf -v oct '%03o' "$x"
  out+="\\0$oct"
  i=$((i + 1))
done
code=$(printf '%b' "$out" | base64 | tr -d '\r\n=' | sed 's/+/-1/g; s/\//-2/g')
sep="?"; [[ "$BASE_URL" == *\?* ]] && sep="&"
echo "($label)"
echo "${BASE_URL}${sep}d=${code}"
