#!/usr/bin/env bash
# +1 выбирает следующий включённый монитор вместе с его текущим рабочим столом.
exec hyprctl eval 'if #hl.get_monitors() > 1 then hl.dispatch(hl.dsp.focus({ monitor = "+1" })) end'
