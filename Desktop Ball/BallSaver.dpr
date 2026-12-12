program BallSaver;
{$R-,S-}

uses
  Windows, Forms, Graphics, Classes, SysUtils, ShlObj;

const
  q = 120; // Slow, smooth rotation

var
  ce: TCanvas;
  s: pbytearray;
  m: array[0..2500, 0..4000, 1..3] of byte;
  mk: array[0..2500, 0..2500] of record x, y, t: smallInt end;
  dx, dy, yc, xc, kx, ky, p, i, j, sx, y, x, z, h, w,
  sch, scw, xr, yr, x1, y1, t, he2, we2, h2, w2: integer;
  kpi2, pi2, r, e, re, rs, rr: real;
  pt, pn: tPoint;
  b, bw: Graphics.TBitmap;

{$R *.res}
{$E scr}

begin
  //SetProcessDPIAware; // Prevents incorrect screen dimensions caused by Windows scaling
  Application.Initialize;

  // Query the actual screen resolution
  scw := screen.Desktopwidth;
  sch := screen.Desktopheight;
  he2 := sch div 2;
  we2 := scw div 2;

  // Sphere size (2/3 of the screen height)
  h := (sch * 2) div 3;
  if Odd(h) then dec(h); // Even number for an exact middle
  h2 := h div 2;
  w := h;
  w2 := h2;

  // Take a desktop screenshot
  ce := TCanvas.Create;
  ce.Handle := GetDC(0);
  b := Graphics.TBitmap.Create;
  b.PixelFormat := pf24bit;
  b.Width := scw;
  b.Height := sch;
  b.Canvas.CopyRect(Rect(0, 0, scw, sch), ce, Rect(0, 0, scw, sch));

  // for Texout on Desktop
  // ce.font.size:=18;
  // ce.font.color:=$FF;
  // ce.font.style:=[fsBold];

  { Textout on Desktop
    with b.canvas do begin
    font:=ce.font;
    textOut(we2-60,he2-40,' github.com ')
    end;
  }

  y1 := (sch - h) div 2;
  x1 := (scw - w) div 2;

  for y := 0 to sch - 1 do
    Move(b.ScanLine[y]^, m[y, 0, 1], scw * 3);

  // Precompute 3D spherical mapping
  pi2 := pi / 2;
  kpi2 := sqrt(pi2);
  re := he2;
  rs := h2;

  for y := 0 to h - 1 do
  begin
    for x := 0 to w - 1 do
    begin
      r := sqrt(sqr(h2 - y) + sqr(w2 - x));
      if (r > 0) and (r <= rs) then
      begin
        rr := r / rs;
        e := ArcTan(sqrt(1 - sqr(rr)) / rr);
        rr := (re - re * e / pi2) / r;
        mk[x, y].x := we2 - trunc((w2 - x) * rr);
        mk[x, y].y := he2 - trunc((h2 - y) * rr);
        mk[x, y].t := trunc(sqrt(e) * 400 / kpi2);
      end
      else
        mk[x, y].t := -1;
    end;
  end;

  // Set the character buffer exactly to the sphere size + movement margin
  bw := Graphics.TBitmap.Create;
  bw.PixelFormat := pf24bit;
  bw.Width := w + 10;
  bw.Height := h + 10;

  GetCursorPos(pn);

  // Slow, steady movement
  dx := -2;
  dy := -2;
  xc := x1;
  yc := y1;

  for j := 1 to 500 do
  begin
    sx := 0;
    for i := 1 to q do
    begin
      GetCursorPos(pt);
      if (abs(pn.x - pt.x) > 5) or (abs(pn.y - pt.y) > 5) then
        Break; // Cleanly exit upon mouse movement

      Application.ProcessMessages;
      inc(sx, scw div q);

      // Retrieve background at the current position (with a buffer to prevent streaking)
      bw.Canvas.CopyRect(Rect(0, 0, w + 10, h + 10),
                         b.Canvas, Rect(xc - 5, yc - 5, xc + w + 5, yc + h + 5));

      // Draw a perfectly round sphere without any deformation
      for y := 0 to h - 1 do
      begin
        s := bw.ScanLine[y + 5];
        p := 5 * 3;
        for x := 0 to w - 1 do
        begin
          t := mk[x, y].t;
          if t <> -1 then
          begin
            xr := mk[x, y].x - sx;
            if xr < 0 then inc(xr, scw);
            yr := mk[x, y].y;
            if yr < 0 then inc(yr, sch);

            z := (m[yr, xr, 1] * t) shr 8;
            if z > 255 then z := 255;
            s[p] := z;

            z := (m[yr, xr, 2] * t) shr 8;
            if z > 255 then z := 255;
            s[p + 1] := z;

            z := (m[yr, xr, 3] * t) shr 8;
            if z > 255 then z := 255;
            s[p + 2] := z;
          end;
          inc(p, 3);
        end;
      end;

      // Draw a sphere
      ce.Draw(xc - 5, yc - 5, bw);
      //Sleep(15);

      // Update position
      inc(xc, dx);
      inc(yc, dy);

      // Precise bouncing off all 4 screen edges (including a 5px buffer margin)

      // Clink glasses on the right:
      if xc + w >= scw - 5 then
      begin
        xc := scw - w - 5;
        dx := -abs(dx);
      end;

      // Clinking glasses:
      if xc <= 5 then
      begin
        xc := 5;
        dx := abs(dx);
      end;

      // Clink glasses at the bottom:
      if yc + h >= sch - 5 then
      begin
        yc := sch - h - 5;
        dy := -abs(dy);
      end;

      // Clink glasses at the top:
      if yc <= 5 then
      begin
        yc := 5;
        dy := abs(dy);
      end;
    end;
  end;

  // Clean up & restore desktop
  ReleaseDC(0, ce.Handle);
  ce.Free;
  b.Free;
  bw.Free;
  SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nil, nil);
end.