;@Ahk2Exe-SetMainIcon  preferences-system-windows.ico

#SingleInstance force

SetWorkingDir %A_ScriptDir%
#include ahk_scripts\anything.ahk
#include ahk_scripts\anything-window-switch.ahk
#include VD\VD.ahk
#include utils_monitor.ahk

;;[Action} : locate application executable in File Manager
; keybinding: TODO
anything_wsext_locate_executable(candidate)
{
    win_title := candidate[1]
    win_id := candidate[2]
    WinGet,procpath,ProcessPath,ahk_id %win_id%
    if (!FileExist(procpath))
    {
        MsgBox,Failed to get ProcessPath for window %win_title%
        return
    }

    IniRead, file_manager_exe, anything-window-switch.ini, Settings, file_manager_exe, explorer.exe
    IniRead, file_manager_options, anything-window-switch.ini, Settings, file_manager_options,
    if (file_manager_exe = "explorer.exe") ;; case-insensitive
    {
        Run,explorer.exe /select`,%procpath%
    }
    else if (!FileExist(file_manager_exe))
    {
        OutputDebug,file manager (%file_manager_exe%) not exist, fall back to explorer
        Run,explorer.exe /select`,%procpath%
    }
    else
    {
        Run,%file_manager_exe% %file_manager_options% %procpath%
    }
}

;;[Action} : move window to monitor center (rescue off-screen window)
; keybinding: TODO
anything_wsext_move_to_monitor_center(candidate)
{
    hWnd := candidate[2]
    WinActivate ,ahk_id  %hWnd%

    CoordMode,Mouse,Screen
    MouseGetPos, xpos, ypos
    mouseMon := PointInWhichMonitor(xpos, ypos)
    OutputDebug,mouse monitor: %mouseMon% (xpos=%xpos%, ypos=%ypos%)

    MoveWindowToMonitorCenter(hWnd, mouseMon)
}

;;[Action} : move window to current monitor (where mouse cursor in)
; keybinding: TODO
anything_wsext_move_to_mouse_monitor(candidate)
{
    win_id:=candidate[2]
    WinGetClass, activeWinClass ,ahk_id %win_id%
    WinGet,wstatus,MinMax,ahk_id %win_id%
    if (wstatus=-1) ;;minimized
    {
        WinRestore ,ahk_id %win_id%
    }
    ; if (activeWinClass="TXGuiFoundation" ) ;qq
    ; {
    ;  WinGetPos , X, Y, ,,ahk_id %win_id%
    ;   MouseClick,Left,X,Y
    ; }
    WinActivate ,ahk_id  %win_id%

    SysGet, moncount, MonitorCount
    MoveActiveWindowToCurrentMonitor(moncount - 1)
}


anything_window_switcher_source["action"].Push("anything_wsext_locate_executable")
anything_window_switcher_source["action_desc"].Push("Locate application in File Manager")

anything_window_switcher_source["action"].Push("anything_wsext_move_to_monitor_center")
anything_window_switcher_source["action_desc"].Push("Move Window to Monitor Center (Rescue off-screen window)")

SysGet, moncount, MonitorCount
if (moncount > 1) {
    anything_window_switcher_source["action"].Push("anything_wsext_move_to_mouse_monitor")
    anything_window_switcher_source["action_desc"].Push("Move to Current Monitor (where mouse cursor in)")
}

;;anything_window_switcher_source["candidate"]:="anything_ws_get_win_candidates"

anything_window_switcher_source["anything-execute-action-at-once-if-one"]:="no"


#Tab::
    ;; auto-adjust anything window size by screen size
    SysGet, mon, MonitorWorkArea, 1
    mon_width := (monRight - monLeft) * 96 / A_ScreenDPI
    mon_height :=(monBottom - monTop) * 96 / A_ScreenDPI
    
    ;; TODO: [multi-monitor] show anything window in current (mouse) monitor

    my_anything_properties:=Object()
    my_anything_properties["win_width"]:= mon_width * 0.8
    my_anything_properties["win_height"]:= mon_height * 0.8
    my_anything_properties["anything_use_large_icon"]:=1
    my_anything_properties["FontSize"]:= 15

    sources:=Array()
    sources.insert(anything_window_switcher_source)
    anything_multiple_sources_with_properties(sources,my_anything_properties)
return