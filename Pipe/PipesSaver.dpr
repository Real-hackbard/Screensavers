program PipesSaver;
{$R-,S-}

{-- IMPORTANT: VIRUS FALSE ALARM
    A virus warning during compilation in Delphi is usually a false positive
    from the antivirus software—newly created .exe files lack a reputation
    history, and heuristic analysis can easily be triggered by specific code
    structures or system calls. In rare cases, the compiler itself may
    actually be infected (as was the case with Win32.Induc in the past).

    When using Ctrl+F9 (Compile), the file is merely created—unlike with F9,
    it is not executed—yet the real-time protection kicks in immediately,
    deleting or blocking the .exe file. }

uses
  Windows, Vcl.Forms, Messages, SysUtils, OpenGL, glu;

{$R *.res}
{$E SCR}

const
  GRID_X = 20;
  GRID_Y = 15;
  GRID_Z = 15;
  STEP_SIZE = 1.0;

type
  TGridCell = Boolean;

var
  h_Wnd: HWND;
  h_DC: HDC;
  h_RC: HGLRC;
  Grid: array[0..GRID_X-1, 0..GRID_Y-1, 0..GRID_Z-1] of TGridCell;
  CurX, CurY, CurZ: Integer;
  LastDir: Integer = -1;
  Quadric: PGLUquadricObj;
  StartMouse: TPoint;
  MouseInitialized: Boolean = False;

procedure ClearGrid;
var
  x, y, z: Integer;
begin
  for x := 0 to GRID_X - 1 do
    for y := 0 to GRID_Y - 1 do
      for z := 0 to GRID_Z - 1 do
        Grid[x, y, z] := False;
end;

{ glColor3f(red, green, blue) sets the current drawing color using three
  floating-point values ​​(GLfloat / Single). }
procedure SetRandomColor;
begin
  glColor3f(0.2 + Random * 0.8, 0.2 + Random * 0.8, 0.2 + Random * 0.8);
end;

procedure ResetPipe;
var
  tries: Integer;
begin
  tries := 0;
  repeat
    // random integers between 0 and GRID_(X,Y,Z) - 1
    CurX := Random(GRID_X);
    CurY := Random(GRID_Y);
    CurZ := Random(GRID_Z);
    Inc(tries);
  until (not Grid[CurX, CurY, CurZ]) or (tries > 200);

  if tries > 200 then
  begin
    ClearGrid;
    // clears OpenGL buffers
    glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT);
    CurX := Random(GRID_X);
    CurY := Random(GRID_Y);
    CurZ := Random(GRID_Z);
  end;

  Grid[CurX, CurY, CurZ] := True;
  LastDir := -1;
  SetRandomColor;

  // Draw the starting sphere
  glPushMatrix;
  // shifts the current OpenGL coordinate system by the vector (x, y, z) (Single / GLfloat)
  glTranslatef(CurX - GRID_X / 2, CurY - GRID_Y / 2, CurZ - GRID_Z / 2 - 18.0);
  gluSphere(Quadric, 0.35, 16, 16);
  // removes the top matrix from the active matrix stack
  glPopMatrix;
end;

procedure StepPipe;
var
  dirs: array[0..5] of Integer;
  count, dir, nx, ny, nz: Integer;
begin
  count := 0;
  // Check all free neighboring cells
  if (CurX + 1 < GRID_X) and (not Grid[CurX + 1, CurY, CurZ]) then begin dirs[count] := 0; Inc(count); end;
  if (CurX - 1 >= 0)     and (not Grid[CurX - 1, CurY, CurZ]) then begin dirs[count] := 1; Inc(count); end;
  if (CurY + 1 < GRID_Y) and (not Grid[CurX, CurY + 1, CurZ]) then begin dirs[count] := 2; Inc(count); end;
  if (CurY - 1 >= 0)     and (not Grid[CurX, CurY - 1, CurZ]) then begin dirs[count] := 3; Inc(count); end;
  if (CurZ + 1 < GRID_Z) and (not Grid[CurX, CurY, CurZ + 1]) then begin dirs[count] := 4; Inc(count); end;
  if (CurZ - 1 >= 0)     and (not Grid[CurX, CurY, CurZ - 1]) then begin dirs[count] := 5; Inc(count); end;

  if count = 0 then
  begin
    ResetPipe;
    Exit;
  end;

  // Prefer to continue building straight ahead (70% chance)
  nx := CurX;
  ny := CurY;
  nz := CurZ;
  dir := -1;
  if (LastDir <> -1) and (Random(100) < 70) then
  begin
    { checks whether movement in all directions (in the positive direction)
      is possible within a three-dimensional grid, and sets the direction to 0 or 1 }
    case LastDir of
      0: if (CurX + 1 < GRID_X) and (not Grid[CurX + 1, CurY, CurZ]) then dir := 0;
      1: if (CurX - 1 >= 0)     and (not Grid[CurX - 1, CurY, CurZ]) then dir := 1;
      2: if (CurY + 1 < GRID_Y) and (not Grid[CurX, CurY + 1, CurZ]) then dir := 2;
      3: if (CurY - 1 >= 0)     and (not Grid[CurX, CurY - 1, CurZ]) then dir := 3;
      4: if (CurZ + 1 < GRID_Z) and (not Grid[CurX, CurY, CurZ + 1]) then dir := 4;
      5: if (CurZ - 1 >= 0)     and (not Grid[CurX, CurY, CurZ - 1]) then dir := 5;
    end;
  end;

  if dir = -1 then
    dir := dirs[Random(count)];

  { saves and restores the current transformation matrix (e.g., GL_MODELVIEW)
    for OpenGL via a matrix stack. }
  glPushMatrix;
  glTranslatef(CurX - GRID_X / 2, CurY - GRID_Y / 2, CurZ - GRID_Z / 2 - 18.0);

  // Ball joint during a change of direction
  if (LastDir <> -1) and (LastDir <> dir) then
    gluSphere(Quadric, 0.32, 16, 16);

  // Align the pipe in the chosen direction and mark it
  case dir of
    0: begin glRotatef(90, 0, 1, 0);  Inc(nx); end;
    1: begin glRotatef(-90, 0, 1, 0); Dec(nx); end;
    2: begin glRotatef(-90, 1, 0, 0); Inc(ny); end;
    3: begin glRotatef(90, 1, 0, 0);  Dec(ny); end;
    4: begin Inc(nz); end;
    5: begin glRotatef(180, 0, 1, 0); Dec(nz); end;
  end;

  { draw an open cylinder (or truncated cone) along the Z-axis using the
    OpenGL Utility Library (GLU). }
  gluCylinder(Quadric, 0.25, 0.25, STEP_SIZE, 16, 1);
  glPopMatrix;

  CurX := nx;
  CurY := ny;
  CurZ := nz;
  Grid[CurX, CurY, CurZ] := True;
  LastDir := dir;
end;

{ Set up an OpenGL rendering context for a form (VCL) and define basic
  graphics states. }
procedure InitGL(Width, Height: Integer);
const
  LightPos: array[0..3] of GLfloat = (10.0, 15.0, 20.0, 1.0);
  LightAmb: array[0..3] of GLfloat = (0.25, 0.25, 0.25, 1.0);
  LightDif: array[0..3] of GLfloat = (0.9, 0.9, 0.9, 1.0);
begin
  glViewport(0, 0, Screen.DesktopWidth, Screen.DesktopHeight);
  glMatrixMode(GL_PROJECTION);
  glLoadIdentity;
  gluPerspective(45.0, Screen.DesktopWidth / Screen.DesktopHeight, 0.1, 100.0);
  glMatrixMode(GL_MODELVIEW);
  glLoadIdentity;

  glEnable(GL_DEPTH_TEST);
  glEnable(GL_LIGHTING);
  glEnable(GL_LIGHT0);
  glEnable(GL_COLOR_MATERIAL);
  glColorMaterial(GL_FRONT, GL_AMBIENT_AND_DIFFUSE);

  glLightfv(GL_LIGHT0, GL_POSITION, @LightPos);
  glLightfv(GL_LIGHT0, GL_AMBIENT, @LightAmb);
  glLightfv(GL_LIGHT0, GL_DIFFUSE, @LightDif);

  glClearColor(0.0, 0.0, 0.0, 1.0);
  glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT);

  Quadric := gluNewQuadric;
  gluQuadricNormals(Quadric, GLU_SMOOTH);
  ClearGrid;
  ResetPipe;
end;

{ This signature defines the standard window procedure of the Windows API. }
function WndProc(hWnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  pt: TPoint;
begin
  case Msg of
    WM_KEYDOWN, WM_LBUTTONDOWN, WM_RBUTTONDOWN:
      PostQuitMessage(0);
    WM_MOUSEMOVE:
      begin
        GetCursorPos(pt);
        if not MouseInitialized then
        begin
          StartMouse := pt;
          MouseInitialized := True;
        end
        else if (Abs(pt.X - StartMouse.X) > 5) or (Abs(pt.Y - StartMouse.Y) > 5) then
          PostQuitMessage(0);
      end;
    WM_DESTROY:
      PostQuitMessage(0);
  else
    Result := DefWindowProc(hWnd, Msg, wParam, lParam);
    Exit;
  end;
  Result := 0;
end;

var
  wc: TWndClass;
  pfd: TPixelFormatDescriptor;
  pf: Integer;
  msg: TMsg;
  scw, sch: Integer;
begin
  // Intercept Windows preview or configuration mode
  if (ParamCount > 0) and (LowerCase(Copy(ParamStr(1), 1, 2)) = '/c') then Exit;

  SetProcessDPIAware;
  Randomize;
  scw := Screen.DesktopWidth;
  sch := Screen.DesktopHeight;

  ZeroMemory(@wc, SizeOf(wc));
  wc.style := CS_OWNDC;
  wc.lpfnWndProc := @WndProc;
  wc.hInstance := hInstance;
  wc.lpszClassName := 'PipesSaver';
  RegisterClass(wc);

  h_Wnd := CreateWindowEx(WS_EX_TOPMOST, 'PipesSaver', '3D Pipes',
    WS_POPUP or WS_VISIBLE, 0, 0, scw, sch, 0, 0, hInstance, nil);

  ShowCursor(False);
  h_DC := GetDC(h_Wnd);

  ZeroMemory(@pfd, SizeOf(pfd));
  pfd.nSize := SizeOf(pfd);
  pfd.nVersion := 1;
  pfd.dwFlags := PFD_DRAW_TO_WINDOW or PFD_SUPPORT_OPENGL;
  pfd.iPixelType := PFD_TYPE_RGBA;
  pfd.cColorBits := 24;
  pfd.cDepthBits := 16;

  pf := ChoosePixelFormat(h_DC, @pfd);
  SetPixelFormat(h_DC, pf, @pfd);
  h_RC := wglCreateContext(h_DC);
  wglMakeCurrent(h_DC, h_RC);

  InitGL(scw, sch);

  while True do
  begin
    while PeekMessage(msg, 0, 0, 0, PM_REMOVE) do
    begin
      if msg.message = WM_QUIT then
      begin
        ShowCursor(True);
        gluDeleteQuadric(Quadric);
        wglMakeCurrent(0, 0);
        wglDeleteContext(h_RC);
        ReleaseDC(h_Wnd, h_DC);
        DestroyWindow(h_Wnd);
        Exit;
      end;
      TranslateMessage(msg);
      DispatchMessage(msg);
    end;

    StepPipe;
    glFlush;
    Sleep(35); // Pipe construction speed (higher = slower)
  end;
end.