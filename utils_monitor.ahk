;; move active window to current monitor (where mouse cursor is)
;; by send Win+Shift+Left/Right
MoveActiveWindowToCurrentMonitor(max_tries=1)
{
    if (max_tries<=0)
    {
        return
    }
    
    GetMonitorRects()
    WinGetPos, X, Y, W, H, A
    x1 := x + W / 2
    y1 := y + H / 2
    winMon := PointInWhichMonitor(x1, y1)
    OutputDebug,window monitor: %winMon%

    MouseGetPos, xpos, ypos
    mouseMon := PointInWhichMonitor(xpos, ypos)
    OutputDebug,mouse monitor: %mouseMon% (xpos=%xpos%, ypos=%ypos%)
    if (mouseMon == winMon)
    {
        return
    }
    else
    {
        ;; Win+Shift+Right: always move to right monitor
        Send,+#{Right}
        ;; it needs some time
        Sleep,300
        ;; in case we have more than two monitors (FIXME: choose the short path: move left or right)
        MoveActiveWindowToCurrentMonitor(max_tries - 1)
    }
}

ALL_MONITOR_RECTS := []
GetMonitorRects()
{
    global ALL_MONITOR_RECTS
    ALL_MONITOR_RECTS := []

    SysGet, count, MonitorCount
    Loop %count%
    {
        SysGet, rect, Monitor, %A_Index%
        OutputDebug, Monitor %A_Index%: left=%rectLeft%, right=%rectRight%, top=%rectTop%, bottom=%rectBottom%
        monitor := {}
        monitor.Left := rectLeft
        monitor.Top := rectTop
        monitor.Right := rectRight
        monitor.Bottom := rectBottom
        ALL_MONITOR_RECTS.Push(monitor)
    }
    return ALL_MONITOR_RECTS
}

IsPointInMonitor(ptX, ptY, monitor)
{
    return (ptX >= monitor.Left && ptX <= monitor.Right && ptY >= monitor.Top && ptY <= monitor.Bottom)
}

PointInWhichMonitor(ptX, ptY)
{
    global ALL_MONITOR_RECTS
    for index, monitor in ALL_MONITOR_RECTS
    {
        if IsPointInMonitor(ptX, ptY, monitor)
            return index
    }

    return -1
}

GetMouseMonitor()
{
    global ALL_MONITOR_RECTS
    if (ALL_MONITOR_RECTS.length() == 0)
    {
        GetMonitorRects()
    }

    if (ALL_MONITOR_RECTS.length() == 1)
    {
        return 1
    }
    else
    {
        MouseGetPos, mouseX, mouseY
        return PointInWhichMonitor(mouseX, mouseY)
    }
}