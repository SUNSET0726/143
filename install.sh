#!/system/bin/sh
ROOT=${OPERIT_WORKFLOW_ROOT:-/sdcard/Download/Operit/workflow}
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DST="$ROOT/143"
mkdir -p "$DST" "$ROOT/state"
cp -f "$HERE"/core/scripts/*.sh "$DST"/
cp -f "$HERE"/optional/vision/peek_enrich.py "$DST"/
[ -f "$DST/vision_adapter.sh" ] || cp "$HERE/optional/vision/vision_adapter.example.sh" "$DST/vision_adapter.sh"
[ -f "$DST/camera_adapter.sh" ] || cp "$HERE/optional/camera/camera_adapter.example.sh" "$DST/camera_adapter.sh"
chmod 755 "$DST"/*.sh 2>/dev/null
chmod 644 "$DST"/*.py 2>/dev/null
cp -f "$HERE/template/workflow.template.json" "$DST/"
echo "INSTALLED $DST"
echo "下一步：在 Operit 导入 workflow.template.json；如使用视觉/相机，替换对应 adapter。"
