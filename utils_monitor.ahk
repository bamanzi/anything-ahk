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

    if (mouseMon == -1)
    {
        return
    }
    else if (winMon == -1)
    {
        ;; rescue off-screen window
        WinGet,hWnd,ID,A
        MoveWindowToMonitorCenter(hWnd, mouseMon)
    }
    else if (mouseMon == winMon)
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

MoveWindowToMonitorCenter(hWnd, monId)
{
    ; 获取指定显示器的工作区坐标（排除任务栏）
    SysGet, wa, MonitorWorkArea, %monId%

    if (waLeft = "")  ; 无效的 monId
        return

    ; 获取当前激活窗口的尺寸
    WinGetPos, , , winW, winH, ahk_id %hWnd%
    if (winW = "" || winH = "")
        return

    ; 计算工作区尺寸
    waW := waRight - waLeft
    waH := waBottom - waTop

    ; 如果窗口尺寸超过工作区，限制为工作区最大值
    newW := (winW > waW) ? waW : winW
    newH := (winH > waH) ? waH : winH

    ; 计算居中坐标
    newX := waLeft + (waW - newW) // 2
    newY := waTop + (waH - newH) // 2

    ; 移动并调整窗口
    WinGetTitle,winTitle,ahk_id %hWnd%
    OutputDebug,WinMove newX=%newX% newY=%newY% newW=%newW% newH=%newH%  window=%winTitle%
    WinMove, ahk_id %hWnd%, , %newX%, %newY%, %newW%, %newH%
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