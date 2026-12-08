function RD=CSTrans(n,RD,WorldCTs,ImgCTs,RefStrat)
% Requires MATLAB R2022b or later (premultiply convention: K and PoseCamera2 replace IntrinsicMatrix, RotationOfCamera2 and TranslationOfCamera2)
% WorldCTs may alternatively be a stereoParameters object (e.g. exported from the Stereo Camera Calibrator app), in which case ImgCTs is ignored
if isa(WorldCTs,'stereoParameters')
	CamParams=WorldCTs; % calibration performed beforehand
else
	CamParams=estimateCameraParameters(ImgCTs,WorldCTs, 'NumRadialDistortionCoefficients',2,'ImageSize',RD.ProcData1(1).ImgSize); % Section 2.2
end
% PoseCamera2 maps camera 1 coordinates to camera 2 coordinates, X2=R*X1+t' (R is the transpose of the legacy RotationOfCamera2, t equals the legacy TranslationOfCamera2); do not apply pose2extr to it
Q1=CamParams.CameraParameters1.K*[eye(3), [0;0;0]]; % camera matrix of camera 1 (world CS coincides with camera 1 CS)
Q2=CamParams.CameraParameters2.K*[CamParams.PoseCamera2.R, CamParams.PoseCamera2.Translation']; % camera matrix of camera 2
B=CamParams.FundamentalMatrix;
for d=1:n, tic
	Xds1=RD.ProcData1(d).Xos+[RD.ProcData1(d).P(1,:); RD.ProcData1(d).P(7,:)]; % Equation (49)
	Xds2=RD.ProcData2(d).Xos+[RD.ProcData2(d).P(1,:); RD.ProcData2(d).P(7,:)]; % Equation (49)
	indValid=find((isnan(Xds1(1,:))+isnan(Xds1(2,:)) +isnan(Xds2(1,:))+isnan(Xds2(2,:)))==0);
	if d==1|RefStrat==1
		RD.DispTrans(d).Xow(:,indValid)=Triangulation(B,Q1,Q2, UndistortPasser(RD.ProcData1(d).Xos(:,indValid)', CamParams.CameraParameters1)',UndistortPasser( RD.ProcData2(d).Xos(:,indValid)', CamParams.CameraParameters2)');
	else
		RD.DispTrans(d).Xow=RD.DispTrans(d-1).Xow;
	end	
	RD.DispTrans(d).Uw(:,indValid)=Triangulation(B,Q1,Q2, UndistortPasser(Xds1(:,indValid)', CamParams.CameraParameters1)',UndistortPasser(Xds2(:, indValid)', CamParams.CameraParameters2)')-RD.DispTrans(d).Xow (:,indValid); % Equation (51)
	RD.DispTrans(d).CamParams=CamParams;
	fprintf('CS transformation image: %d/%d\t\ttime:%.3f\n',d,n,toc);
end