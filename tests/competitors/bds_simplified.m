function [xopt,fopt]=bds_simplified(fun,x0) % x0 must be a column vector.
n=length(x0); maxfun=500*n;
alpha_tol=1e-6; alpha=ones(1,n); expand=2;
shrink=0.5; c=eps; D=kron(eye(n),[1,-1]);
blocks=reshape(1:2*n,2,n).';
stop=false; nf=1; xbase=x0; fbase=fun(x0); xopt=x0; fopt=fbase;
for iter=1:maxfun
  for i=1:n
    ind=blocks(i,:);
    [xnew,fnew,sub_stop,sub_nf,ind]=...
      inner_direct_search(fun,xbase,fbase,D(:,ind),...
      ind,alpha(i),c,maxfun-nf);
    nf=nf+sub_nf; if fnew<fopt, xopt=xnew; fopt=fnew; end
    blocks(i,:)=ind; success=fnew+c*alpha(i)^2<fbase;
    alpha(i)=alpha(i)*(success*expand+(1-success)*shrink);
    if success, xbase=xnew; fbase=fnew; end
    if sub_stop, stop=true; break; end
    if all(alpha<alpha_tol) || nf>=maxfun, stop=true; break; end
  end; if stop,break;end
end
end
function [xopt,fopt,stop,nf,ind]=...
  inner_direct_search(fun,xbase,fbase,D,ind,alpha,c,submaxfun)
stop=false; nf=0; fopt=fbase; xopt=xbase;
for j=1:length(ind)
  xnew=xbase+alpha*D(:,j); fnew=fun(xnew); nf=nf+1;
  if fnew<fopt, xopt=xnew; fopt=fnew; end
  if fnew<=-inf || nf>=submaxfun, stop=true; break; end
  if fnew+c*alpha^2<fbase,ind(1:j)=ind([j,1:j-1]);break;end
end
end
