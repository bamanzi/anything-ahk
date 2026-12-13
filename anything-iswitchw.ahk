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

;; enumerate all windows of current application
anything_ws_get_win_candidates_same_exe()
{
    global anything_ws_icon_imageListId
    global anything_wid
    global anything_properties
    global  exclude_windows_by_class
    global anything_window_switcher_with_assign_keys_candidates

    WinGetClass, win_class, A
    WinGet, exe_path, ProcessPath, A

    candidates :=Array()
    WinGet, id, list, ahk_class %win_class% ahk_exe %exe_path%
    Loop, %id%
    {
        candidate:=Array()
        StringTrimRight, this_id, id%a_index%, 0
        WinGetTitle, title, ahk_id %this_id%
        WinGetClass, activeWinClass ,ahk_id %this_id%

        ; FIXME: windows with empty titles?
        if title =
            continue

        ; exclude "current anything window"
        if anything_wid and anything_wid = this_id
        {
            continue
        }

        ; don't add the switcher window
        ; if switcher_id = %this_id%
        ;   continue
        if (anything_window_switcher_with_assign_keys_candidates[this_id])
        {
          display:= anything_ws_get_processname(this_id) . " _ " .  anything_window_switcher_with_assign_keys_candidates[this_id]  . " _ " . title
        }else
        {
          display:= anything_ws_get_processname(this_id) . " _ " . title
        }

        candidate.insert(display)
        candidate.insert(this_id)
        candidate.insert(title)
        candidates.insert(candidate)
    }

    ;;;;;;;;;;;;;;;;;;;start (if window count >=2 ,move previous activated window first);;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
    if(candidates.MaxIndex() >1)
    {
        candidates.insert(2, candidates.remove(1))
    }
    ;;;;;;;;;;;;;;;;;;;end (if window count >=2 ,move previous activated window first);;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

    ;;;;;;;;;;;;;;;;;;;start (get icons for all windows);;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
    anything_ws_icon_imageListId := IL_Create(candidates.MaxIndex(),5,anything_properties["anything_use_large_icon"])
    for key,candidate in candidates
    {
        this_id:= candidate[2]
        anything_add_window_icon_2_imageList(this_id,anything_properties["anything_use_large_icon"],anything_ws_icon_imageListId)
    }
    ;;;;;;;;;;;;;;;;;;;;end (get icons for all windows);;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

    return candidates
}

;;===================================
;; MULTIPLE MONITORS
;;===================================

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

;;===========================================
;; VIRTUAL DESKTOPS (WINDOWS 10/11 BUILT-IN)
;;===========================================

;;[Action} : move window to current virtual desktop
; keybinding: TODO
anything_wsext_move_to_current_desktop(candidate)
{
    hWnd := candidate[2]

    curDesk := VD.getCurrentDesktopNum()
    winDesk := VD.getDesktopNumOfWindow("ahk_id " . hWnd)

    ;; 0 means "Show on all desktops"
    if (winDesk == 0) or (winDesk == curDesk)
    {
        return
    }
    VD.MoveWindowToCurrentDesktop("ahk_id " . hWnd)
}

anything_wsext_move_to_desktop(candidate, vd)
{
    hWnd := candidate[2]

    curDesk := VD.getCurrentDesktopNum()
    winDesk := VD.getDesktopNumOfWindow("ahk_id " . hWnd)

    ;; 0 means "Show on all desktops"
    if (winDesk == 0) or (winDesk == curDesk)
    {
        return
    }
    VD.MoveWindowToDesktopNum("ahk_id " . hWnd, vd)
}

anything_wsext_move_to_desktop_1(candidates)
{
    anything_wsext_move_to_desktop(candidates, 1)
}

anything_wsext_move_to_desktop_2(candidates)
{
    anything_wsext_move_to_desktop(candidates, 2)
}

anything_wsext_move_to_desktop_3(candidates)
{
    anything_wsext_move_to_desktop(candidates, 3)
}

anything_wsext_move_to_desktop_4(candidates)
{
    anything_wsext_move_to_desktop(candidates, 4)
}

;; wrap anything_ws_get_win_candidates() with additional VD number
;; expectVD:
;; -1: current desktop
;; 9: all desktops
;; 0: pinned windows
;; 1: first virtual desktop
;; 2: ...
;; 3: ...
;; 4: ...
anything_ws_get_win_candidates_with_VD(expectVD)
{
    global anything_ws_icon_imageListId
    global anything_properties

    candidates := anything_ws_get_win_candidates()

    if (A_DetectHiddenWindows != "On")
    {
        return candidates
    }

    candidatesWithVD :=Array()
    Loop % candidates.Length()
    {
        wininfo := candidates[A_Index]
        display := wininfo[1]
        hwnd := wininfo[2]
        title := wininfo[3]

        winVD := VD.getDesktopNumOfWindow("ahk_id " . hwnd)
        if (winVD >= 0)
        {
            show := false
            if (expectVD==-1) ;; show windows of current desktop
            {
                ;; windows of other desktops would be filtered by 'DetectHiddenWindows,Off'
                show := true
            }
            else if (expectVD>0 && expectVD<9)
            {
                show := (winVD==expectVD || winVD==0)
            }
            Else if (expectVD==0) ;; pinned windows
            {
                show := winVD==0
            }
            else ;; expectedVD=9: all desktops
            {
                show := true
            }
            
            if (show)
            {
                wininfo[1] := display . "@VD" . winVD
                OutputDebug,add window to list: VD=%winVD%, title=%display%
                candidatesWithVD.push(wininfo)
            }
        }
    }

    ;; get icons for all windows
    anything_ws_icon_imageListId := IL_Create(candidatesWithVD.MaxIndex(), 5, anything_properties["anything_use_large_icon"])
    for key,candidate in candidatesWithVD
    {
        this_id:= candidate[2]
        anything_add_window_icon_2_imageList(this_id, anything_properties["anything_use_large_icon"], anything_ws_icon_imageListId)
    }
    return candidatesWithVD
}

;; pinned windows
anything_ws_get_win_candidates_with_VD_pinned()
{
    return anything_ws_get_win_candidates_with_VD(0)
}
;; all windows on virtual desktop #1
anything_ws_get_win_candidates_with_VD1()
{
    return anything_ws_get_win_candidates_with_VD(1)
}

anything_ws_get_win_candidates_with_VD2()
{
    return anything_ws_get_win_candidates_with_VD(2)
}

anything_ws_get_win_candidates_with_VD3()
{
    return anything_ws_get_win_candidates_with_VD(3)
}

anything_ws_get_win_candidates_with_VD4()
{
    return anything_ws_get_win_candidates_with_VD(4)
}

;; windows on all virtual desktops
anything_ws_get_win_candidates_with_VD_all()
{
    return anything_ws_get_win_candidates_with_VD(9)
}

;;===================================
;; MAIN
;;===================================

anything_window_switcher_source["action"].Push("anything_wsext_locate_executable")
anything_window_switcher_source["action_desc"].Push("Locate application in File Manager")

anything_window_switcher_source["action"].Push("anything_wsext_move_to_monitor_center")
anything_window_switcher_source["action_desc"].Push("Move Window to Monitor Center (Rescue off-screen window)")


anything_iswitchw(func_enum_candidates)
{
    global anything_window_switcher_source
    iswitchw_source := anything_window_switcher_source.Clone()

    ;; ##### anything window size & position #######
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

    ;; ##### candidates #######
    if (func_enum_candidates=="anything_ws_get_win_candidates" || VD.getCount()<=1) {
        ;; current virtual desktop only
        DetectHiddenWindows,Off
    } else {
        DetectHiddenWindows,On
    }
    OutputDebug,set candidate function to %func_enum_candidates%
    iswitchw_source["candidate"] := func_enum_candidates

    ;;###### actions #######
    actions := iswitchw_source["action"].Clone()
    actions_desc := iswitchw_source["action_desc"].Clone()

    ;; multiple monitor
    SysGet, moncount, MonitorCount
    if (moncount > 1) {
        actions.Push("anything_wsext_move_to_mouse_monitor")
        actions_desc.Push("Move to Current Monitor (where mouse cursor in)")
    }

    ;; virtual desktop
    if VD.getCount()>1
    {
        actions.Push("anything_wsext_move_to_desktop_1")
        actions.Push("anything_wsext_move_to_desktop_2")
        actions.Push("anything_wsext_move_to_desktop_3")
        actions.Push("anything_wsext_move_to_desktop_4")
        actions_desc.Push("Move to Virtual Desktop 1")
        actions_desc.Push("Move to Virtual Desktop 2")
        actions_desc.Push("Move to Virtual Desktop 3")
        actions_desc.Push("Move to Virtual Desktop 4")

        actions.Push("anything_wsext_move_to_current_desktop")
        actions_desc.Push("Move window to current desktop")

        ;; TODO: pin / unpin
    }

    iswitchw_source["action"] := actions
    iswitchw_source["action_desc"] := actions_desc

    iswitchw_source["anything-execute-action-at-once-if-one"]:="no"
    iswitchw_source["anything-execute-action-at-once-if-one-even-no-keyword"]:="no"

    ;;##### finally #######
    sources := Array()
    sources.insert(iswitchw_source)
    anything_multiple_sources_with_properties(sources,my_anything_properties)
    return
}

#Tab:: anything_iswitchw("anything_ws_get_win_candidates")

#+Tab::anything_iswitchw("anything_ws_get_win_candidates_with_VD_all")
#`::   anything_iswitchw("anything_ws_get_win_candidates_with_VD_pinned")
#F1::  anything_iswitchw("anything_ws_get_win_candidates_with_VD1")
#F2::  anything_iswitchw("anything_ws_get_win_candidates_with_VD2")
#F3::  anything_iswitchw("anything_ws_get_win_candidates_with_VD3")
#F4::  anything_iswitchw("anything_ws_get_win_candidates_with_VD4")

;; switch between windows of current application
#Enter::anything_iswitchw("anything_ws_get_win_candidates_same_exe")