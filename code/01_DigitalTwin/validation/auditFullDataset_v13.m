function A=auditFullDataset_v13(DS)
if nargin<1
    S=load('results/ESP_RUL_Full_Dataset_v13.mat'); DS=S.DS;
end
A=auditCore_v13(DS);
end
