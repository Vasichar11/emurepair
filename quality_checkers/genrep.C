void draw_canvas(const char *file,  const char *canvas, const char *pic);                                                                                                 
void repcp();
void reptag();
void repal();

void genrep()
{
  repal();
  //repcp();
  //reptag();
}

void reptag()
{
  for( int i=1; i<=57; i++ )  {
    gSystem->Exec( Form("mv p%3.3d/123.%d.1.0.gif report/tag/%3.3d_1.tag.gif",i,i,i) );
    gSystem->Exec( Form("mv p%3.3d/123.%d.2.0.gif report/tag/%3.3d_2.tag.gif",i,i,i) );
  }
}

void repal()
{
  for( int i=1; i<=56; i++ )
    draw_canvas( Form("AFF/123.%d.0.0_123.%d.0.0.al.root",i+1,i), "report_al", Form("report/al/%3.3d.png",i) );
}

void repcp()
{
  for( int i=1; i<=57; i++ )
    draw_canvas( Form("p%3.3d/123.%d.0.0.0.cp.root",i,i), "report", Form("report/cp/%3.3d.png",i) );
}

void draw_canvas(const char *name, const char *canvas, const char *out)
{
  TFile *f = new TFile( name );
  TCanvas *c = (TCanvas*)(f->Get(canvas));
  c->Draw();
  c->SaveAs( out );
  f->Close();
}
