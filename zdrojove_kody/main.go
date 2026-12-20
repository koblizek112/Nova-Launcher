//go:build windows

// Nova Launcher by Noxx v4 - jedno .exe, nativni Windows aplikace.
// Vestavene okno (WinForms) je zabalene uvnitr; zadny .bat neni potreba.
package main

import (
	"bytes"
	_ "embed"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"syscall"
	"time"
	"unsafe"
)

//go:embed nova.ps1
var script []byte

//go:embed logo.png
var logoPNG []byte

//go:embed icon.png
var iconPNG []byte

func msgBox(text string) {
	u := syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW")
	t, _ := syscall.UTF16PtrFromString(text)
	c, _ := syscall.UTF16PtrFromString("Nova Launcher")
	u.Call(0, uintptr(unsafe.Pointer(t)), uintptr(unsafe.Pointer(c)), 0x10)
}

func tail(s string, n int) string {
	if len(s) > n {
		return s[len(s)-n:]
	}
	return s
}

func main() {
	dir := filepath.Join(os.TempDir(), "NovaLauncherByNoxx")
	_ = os.MkdirAll(dir, 0o755)
	path := filepath.Join(dir, "nova.ps1")
	data := script
	if !bytes.HasPrefix(data, []byte{0xEF, 0xBB, 0xBF}) { // PowerShell 5.1 potrebuje UTF-8 BOM
		data = append([]byte{0xEF, 0xBB, 0xBF}, data...)
	}
	_ = os.WriteFile(filepath.Join(dir, "logo.png"), logoPNG, 0o644)
	_ = os.WriteFile(filepath.Join(dir, "icon.png"), iconPNG, 0o644)
	if err := os.WriteFile(path, data, 0o644); err != nil {
		msgBox("Nelze zapsat soubor: " + err.Error())
		return
	}
	ps := filepath.Join(os.Getenv("SystemRoot"), "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
	if _, err := os.Stat(ps); err != nil {
		ps = "powershell.exe"
	}
	logPath := filepath.Join(dir, "runtime.log")
	flag := filepath.Join(dir, "safe.flag")
	closedOK := func() bool {
		b, _ := os.ReadFile(logPath)
		return strings.Contains(string(b), "okno zavreno") && !strings.Contains(string(b), "FATAL")
	}
	run := func(safe bool) {
		cmd := exec.Command(ps, "-NoLogo", "-NoProfile", "-ExecutionPolicy", "Bypass", "-STA", "-WindowStyle", "Hidden", "-File", path)
		cmd.SysProcAttr = &syscall.SysProcAttr{CreationFlags: 0x08000000}
		cmd.Env = os.Environ()
		if safe {
			cmd.Env = append(cmd.Env, "NOVA_SAFE=1")
		}
		var stderr bytes.Buffer
		cmd.Stderr = &stderr
		_ = cmd.Run()
		if stderr.Len() > 0 {
			_ = os.WriteFile(filepath.Join(dir, "error.log"), stderr.Bytes(), 0o644)
		}
	}
	_ = os.WriteFile(filepath.Join(dir, "wrapper.log"), []byte("wrapper spusten: "+ps+"\n"), 0o644)

	_, flagErr := os.Stat(flag)
	safe := flagErr == nil
	hung := time.AfterFunc(60*time.Second, func() {
		b, _ := os.ReadFile(logPath)
		if !strings.Contains(string(b), "okno se otevira") {
			msgBox("Nova se nacita nezvykle dlouho. Posledni radky logu:\n\n" + tail(string(b), 1200) + "\n\nSoubory: " + dir)
		}
	})
	defer hung.Stop()

	run(safe)
	if !closedOK() && !safe {
		// plny vzhled se zhroutil -> zkus jednoduchy vzhled a zapamatuj si to
		b, _ := os.ReadFile(logPath)
		_ = os.WriteFile(filepath.Join(dir, "runtime-pokus1.log"), b, 0o644)
		run(true)
		if closedOK() {
			_ = os.WriteFile(flag, []byte("1"), 0o644)
			return
		}
	}
	if !closedOK() {
		b, _ := os.ReadFile(logPath)
		msgBox("Nova skoncila chybou.\n\n" + tail(string(b), 1200) + "\n\nSoubory: " + dir)
	}
}
