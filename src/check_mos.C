void cms1(int pl)
{
  float limX= 10;
  float limY= 5;
  TCut cut("s2.eW>50");

  gStyle->SetPalette(55);
  gStyle->SetOptStat("ne");
  TH2F *h1 = (TH2F*)(gDirectory->Get(Form("hxy_%d_%d",pl,1)));
  TH2F *h2 = (TH2F*)(gDirectory->Get(Form("hxy_%d_%d",pl,2)));

  TCanvas *c = new TCanvas(Form("mos%d",pl),Form("mosaic at pl %d",pl),2000,1200);
  c->Divide(3,2);
  c->cd(1);  h1->SetMaximum(300); h1->Draw("colz");
  c->cd(4);  h2->SetMaximum(300); h2->Draw("colz");

  c->cd(2);
  couples->Draw("s2.eX-s1.eX:s1.eY:s1.eX>>hx1(260,0,200000,354,0,200000,100,-10,10)","s1.Side()==1" && cut,"prof colz");
  TProfile2D *hx1 = (TProfile2D*)(gDirectory->Get("hx1"));
  hx1->SetTitle( Form("dx side 1 with lim = %.1f",limX) );
  hx1->SetMinimum(-limX);  hx1->SetMaximum(limX);
  c->cd(3);
  couples->Draw("s2.eY-s1.eY:s1.eY:s1.eX>>hy1(260,0,200000,354,0,200000,100,-10,10)","s1.Side()==1" && cut,"prof colz");
  TProfile2D *hy1 = (TProfile2D*)(gDirectory->Get("hy1"));  
  hy1->SetTitle( Form("dy side 1 with lim = %.1f",limY) );
  hy1->SetMinimum(-limY);  hy1->SetMaximum(limY);

  c->cd(5);
  couples->Draw("s2.eX-s1.eX:s1.eY:s1.eX>>hx2(260,0,200000,354,0,200000,100,-10,10)","s1.Side()==2" && cut,"prof colz");
  TProfile2D *hx2 = (TProfile2D*)(gDirectory->Get("hx2"));  
  hx2->SetTitle( Form("dx side 2 with lim = %.1f",limX) );
  hx2->SetMinimum(-limX);  hx2->SetMaximum(limX);

  c->cd(6);
  couples->Draw("s2.eY-s1.eY:s1.eY:s1.eX>>hy2(260,0,200000,354,0,200000,100,-10,10)","s1.Side()==2" && cut,"prof colz");
  TProfile2D *hy2 = (TProfile2D*)(gDirectory->Get("hy2"));  
  hy2->SetTitle( Form("dy side 2 with lim = %.1f",limY) );
  hy2->SetMinimum(-limY);  hy2->SetMaximum(limY);

  c->SaveAs(Form("mos%2.2d.png",pl));
}



void check_mos_side( int side )
{
  TCut cside("cside",Form("s1.Side()==%d",side));

  TCanvas *c = new TCanvas(Form("mos%d",side),Form("mosaic at side %d",side),1100,800);
  c->Divide(3,2);

  TTree *couples = (TTree*)(gDirectory->Get("couples"));
  c->cd(1);
  couples->Draw("s2.eW:s2.eY:s2.eX",cside,"prof colz");
  gStyle->SetOptStat("n");

  c->cd(4);
  couples->Draw("s2.eW",cside);
  gStyle->SetOptStat("nemr");

  c->cd(2);
  couples->Draw("s2.eX-s1.eX:s2.eY",cside,"l*");
  c->cd(5);
  couples->Draw("s2.eY-s1.eY:s2.eX",cside,"l*");
  gStyle->SetOptStat("n");

  c->cd(3);
  couples->Draw("s2.eX-s1.eX",cside);
  c->cd(6);
  couples->Draw("s2.eY-s1.eY",cside);
  gStyle->SetOptStat("nemr");
}

void check_mos(int i=1)
{
  cms1(i);
  //  check_mos_side(1);
  //  check_mos_side(2);
}
