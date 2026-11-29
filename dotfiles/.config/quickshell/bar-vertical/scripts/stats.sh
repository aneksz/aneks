#!/usr/bin/env bash
# One line of JSON with everything the vertical bar shows:
# {"cpu":17,"cpuTemp":39,"gpu":5,"gpuTemp":41,"gpuMem":812,"gpuMemTotal":6144,
#  "ram":8.1,"ramTotal":15.6,"home":[120,450],"data":[800,1800]}
# Sizes are GiB; temperatures whole °C; anything unavailable is null.

cpu_sample() { awk '/^cpu /{print $2+$3+$4+$5+$6+$7+$8, $5+$6}' /proc/stat; }
read -r t1 i1 < <(cpu_sample); sleep 0.4; read -r t2 i2 < <(cpu_sample)
cpu=$(awk -v t=$((t2 - t1)) -v i=$((i2 - i1)) 'BEGIN{print (t>0) ? int((1 - i/t) * 100 + 0.5) : "null"}')

cpu_temp=null
for h in /sys/class/hwmon/hwmon*; do
    case "$(cat "$h/name" 2>/dev/null)" in
        k10temp|zenpower|coretemp)
            [ -r "$h/temp1_input" ] && cpu_temp=$(( ($(cat "$h/temp1_input") + 500) / 1000 )); break ;;
    esac
done

gpu=null gpu_temp=null gpu_mem=null gpu_mem_total=null
if command -v nvidia-smi >/dev/null; then
    IFS=', ' read -r g_t g_u g_m g_mt < <(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,memory.used,memory.total \
        --format=csv,noheader,nounits 2>/dev/null | head -n1)
    r() { awk -v v="$1" 'BEGIN{ if (v ~ /^[0-9.]+$/) print int(v + 0.5); else print "null" }'; }
    gpu_temp=$(r "$g_t"); gpu=$(r "$g_u"); gpu_mem=$(r "$g_m"); gpu_mem_total=$(r "$g_mt")
fi

read -r ram ram_total < <(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2}
    END{printf "%.1f %.1f\n", (t-a)/1048576, t/1048576}' /proc/meminfo)

disk() { df -B1 --output=avail,size "$1" 2>/dev/null | awk 'NR==2{printf "[%.0f,%.0f]", $1/1073741824, $2/1073741824}'; }
home=$(disk "$HOME"); data=$(disk /mnt/data)

uptime=$(awk '{print int($1)}' /proc/uptime)
host=$(uname -n)

printf '{"uptime":%s,"host":"%s","user":"%s","cpu":%s,"cpuTemp":%s,"gpu":%s,"gpuTemp":%s,"gpuMem":%s,"gpuMemTotal":%s,"ram":%s,"ramTotal":%s,"home":%s,"data":%s}\n' \
    "$uptime" "$host" "${USER:-$(id -un)}" "$cpu" "$cpu_temp" "$gpu" "$gpu_temp" "$gpu_mem" "$gpu_mem_total" "$ram" "$ram_total" "${home:-null}" "${data:-null}"
