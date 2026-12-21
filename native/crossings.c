/* Optional MATLAB accelerator. Inputs: N-by-M real samples, H, last level,
 * count threshold. The first point updates the Schmitt trigger without
 * counting an edge across a symbol boundary, as in hysteresis_rx.m. */
#include "mex.h"
void mexFunction(int nlhs, mxArray **plhs, int nrhs, const mxArray **prhs) {
    if (nrhs!=4 || nlhs!=2 || !mxIsDouble(prhs[0]) || mxIsComplex(prhs[0]) ||
        mxIsSparse(prhs[0]) || !mxGetM(prhs[0]) || mxGetNumberOfDimensions(prhs[0])!=2)
        mexErrMsgIdAndTxt("radio:shape","Expected [bits,level]=crossings(Y,H,level,threshold)");
    for (int j=1;j<4;j++)
        if (mxGetNumberOfElements(prhs[j])!=1 || !(mxIsNumeric(prhs[j])||mxIsLogical(prhs[j])))
            mexErrMsgIdAndTxt("radio:scalar","Expected scalars");
    const double *y=mxGetPr(prhs[0]);
    const mwSize n=mxGetM(prhs[0]), m=mxGetN(prhs[0]);
    const double h=mxGetScalar(prhs[1]), threshold=mxGetScalar(prhs[3]);
    int level=mxGetScalar(prhs[2])!=0;
    plhs[0]=mxCreateLogicalMatrix(1,m);
    mxLogical *out=(mxLogical *)mxGetData(plhs[0]);
    for (mwSize k=0;k<m;k++) {
        mwSize count=0;
        for (mwSize j=0;j<n;j++) {
            const double sample=*y++;
            const int next=(sample>=h) | (level & (sample > -h));
            count+=(j!=0) & (level!=next);
            level=next;
        }
        out[k]=count>=threshold;
    }
    plhs[1]=mxCreateLogicalScalar(level);
}
