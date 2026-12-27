/* Turns off Office's shadow windows: the system drop shadow (ribbon DropShadowTop) and each frame's glow border (WM_MSO) */
#include <windows.h>
#include <stdio.h>
#include <string.h>

#define WM_MSO (WM_USER + 0x0900)
#define MSO_OMFRAMEENABLESHADOW 0x0075

static const wchar_t *frame_classes[] = {
    L"OpusApp", L"XLMAIN", L"PPTFrameClass", L"rctrl_renwnd32", L"OMain",
    L"MSWinPub", L"Framework::CFrame", L"VISIOA", NULL,
};

#define MAX_DONE 256
static HWND done[MAX_DONE];
static int done_count;
static int frames_seen;
static int frames_now;

static int is_done(HWND w)
{
    for (int i = 0; i < done_count; i++)
        if (done[i] == w) return 1;
    return 0;
}

static void prune_done(void)
{
    int j = 0;
    for (int i = 0; i < done_count; i++)
        if (IsWindow(done[i])) done[j++] = done[i];
    done_count = j;
}

static BOOL CALLBACK visit(HWND w, LPARAM verbose)
{
    wchar_t cls[64];
    if (!GetClassNameW(w, cls, 64)) return TRUE;
    for (int i = 0; frame_classes[i]; i++) {
        if (wcscmp(cls, frame_classes[i])) continue;
        frames_now++;
        if (is_done(w)) return TRUE;
        DWORD_PTR r;
        if (SendMessageTimeoutW(w, WM_MSO, MSO_OMFRAMEENABLESHADOW, 0, SMTO_ABORTIFHUNG, 2000, &r)) {
            if (done_count < MAX_DONE) done[done_count++] = w;
            frames_seen++;
            if (verbose) printf("shadow off: %ls %p\n", cls, (void *)w);
        }
        return TRUE;
    }
    return TRUE;
}

int main(int argc, char **argv)
{
    int once = argc > 1 && !strcmp(argv[1], "once");
    if (once) {
        BOOL shadow = FALSE;
        SystemParametersInfoW(SPI_GETDROPSHADOW, 0, &shadow, 0);
        printf("system drop shadow: %s\n", shadow ? "on" : "off");
        EnumWindows(visit, 1);
        printf("frames: %d\n", frames_now);
        return 0;
    }
    HANDLE m = CreateMutexW(NULL, TRUE, L"Local\\office-noshadow");
    if (GetLastError() == ERROR_ALREADY_EXISTS) return 0;
    BOOL shadow = FALSE;
    if (SystemParametersInfoW(SPI_GETDROPSHADOW, 0, &shadow, 0) && shadow)
        SystemParametersInfoW(SPI_SETDROPSHADOW, 0, (PVOID)FALSE, SPIF_UPDATEINIFILE | SPIF_SENDCHANGE);
    DWORD idle_ms = 0;
    for (;;) {
        frames_now = 0;
        prune_done();
        EnumWindows(visit, 0);
        idle_ms = frames_now ? 0 : idle_ms + 250;
        if (idle_ms >= (frames_seen ? 30000u : 300000u)) break;
        Sleep(250);
    }
    CloseHandle(m);
    return 0;
}
