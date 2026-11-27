#NoEnv
#SingleInstance Force
SendMode Input
SetWorkingDir %A_ScriptDir%

; true enquanto o chat do Minecraft está aberto (ver bloco do Minecraft no fim)
mcChat := false

CapsLock::
    if GetKeyState("Shift", "P")
    {
        Send {CapsLock}
    }
    else
    {
        ; o Esc enviado pelo script não dispara o ~Esc lá embaixo, então fecha aqui
        mcChat := false
        Send {Escape}
    }
return

; CapsLock como prefixo pras setas
CapsLock & j::Send {Down}
CapsLock & k::Send {Up}
CapsLock & h::Send {Left}
CapsLock & l::Send {Right}

; Redefinições com CTRL
^p::Send {Up}
^n::Send {Down}

; Alt + Enter -> Abre o Windows Terminal
!Enter::
    Run, wt.exe
return

; Alt + Q -> Fecha a janela ativa
!q::
    WinClose, A
return

; Alt + F -> Maximiza ou Restaura a janela ativa
!f::
    WinGet, WinState, MinMax, A
    if (WinState = 1)
        WinRestore, A
    else
        WinMaximize, A
return

; Alt + hjkl -> foca a janela vizinha naquela direção, como no Hyprland.
; Atravessa os dois monitores, porque olha a posição na tela e não o monitor.
!h::FocarVizinha(-1, 0)
!l::FocarVizinha(1, 0)
!k::FocarVizinha(0, -1)
!j::FocarVizinha(0, 1)

; Minecraft: Z -> survival, X -> creative. Só vale com a janela do jogo em foco.
; Com o chat aberto (T ou /) as teclas digitam normal; Enter ou Esc fecha.
#IfWinActive Minecraft ahk_exe javaw.exe
~t::
~/::
    mcChat := true
return

~Enter::
~NumpadEnter::
~Esc::
    mcChat := false
return

$z::McComando("z", "gamemode survival")
$x::McComando("x", "gamemode creative")
#IfWinActive

McComando(tecla, comando) {
    global mcChat
    if (mcChat) {
        Send %tecla%
        return
    }
    Send /
    Sleep 150  ; espera o chat abrir, senão as primeiras letras se perdem
    SendRaw %comando%
    Send {Enter}
}

; Escolhe a janela cujo centro está mais à frente na direção (dx, dy).
; Desvio de lado pesa o dobro, pra não pular na diagonal quando há uma reto.
; WinGet List vem do topo para o fundo, então no empate ganha a que está por cima.
FocarVizinha(dx, dy) {
    WinGet, ativa, ID, A
    WinGetPos, ax, ay, aw, ah, ahk_id %ativa%
    acx := ax + aw / 2, acy := ay + ah / 2
    melhor := "", melhorNota := ""
    WinGet, lista, List
    Loop, %lista% {
        id := lista%A_Index%
        if (id = ativa || !JanelaDeVerdade(id))
            continue
        WinGetPos, x, y, w, h, ahk_id %id%
        ddx := x + w / 2 - acx, ddy := y + h / 2 - acy
        frente := ddx * dx + ddy * dy
        if (frente <= 0)
            continue
        nota := frente + 2 * (Abs(ddx * dy) + Abs(ddy * dx))
        if (melhor = "" || nota < melhorNota)
            melhor := id, melhorNota := nota
    }
    if (melhor != "")
        WinActivate, ahk_id %melhor%
}

; Fora: minimizada, sem título, janela de ferramenta, a área de trabalho e a barra
; de tarefas, e a que o DWM esconde (app UWP suspenso, outra área de trabalho virtual).
JanelaDeVerdade(id) {
    WinGet, estado, MinMax, ahk_id %id%
    if (estado = -1)
        return false
    WinGetTitle, titulo, ahk_id %id%
    if (titulo = "")
        return false
    WinGet, exEstilo, ExStyle, ahk_id %id%
    if (exEstilo & 0x80)  ; WS_EX_TOOLWINDOW
        return false
    WinGetClass, classe, ahk_id %id%
    if classe in Progman,WorkerW,Shell_TrayWnd,Shell_SecondaryTrayWnd
        return false
    VarSetCapacity(camuflada, 4, 0)
    DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", id, "UInt", 14, "Ptr", &camuflada, "UInt", 4)  ; DWMWA_CLOAKED
    if NumGet(camuflada, 0, "UInt")
        return false
    return true
}
