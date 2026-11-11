classdef ScientificExactCopyCodec_v3
%SCIENTIFICEXACTCOPYCODEC_V3 Reversible references to exact plain-value copies.
% Callers declare finite path pairs; this module selects no scientific fields.
% Paths use scalar-struct field names and positive cell/struct indices, never
% evaluated expressions. A replacement must end at a scalar-struct field.
% Canonical values stay in the payload; the ordered ledger reverses nested
% changes before earlier containing copies. Unequal/missing values stay literal.
    methods (Static)
        function [encoded,ledger]=apply(original,pairs,context)
            if nargin<3,context=[];end
            assert(iscell(pairs));encoded=original;operations={};outcomes=cell(size(pairs));
            originalDigest=C1ScientificDigest_v3(original);
            for k=1:numel(pairs)
                ScientificExactCopyCodec_v3.check(context);
                pair=pairs{k};target=pair.target_path;reference=pair.reference_path;
                ScientificExactCopyCodec_v3.path(target);ScientificExactCopyCodec_v3.path(reference);
                assert(~isequal(target,reference),'ScientificCopy:SelfReference','A value cannot reference itself.');
                available=ScientificExactCopyCodec_v3.exists(encoded,target)&& ...
                    ScientificExactCopyCodec_v3.exists(encoded,reference);
                row=struct('target_path',{target},'reference_path',{reference}, ...
                    'both_values_present',available,'exact_copy_replaced',false);
                if available
                    assert(~isequal(ScientificExactCopyCodec_v3.normalized(encoded,target), ...
                        ScientificExactCopyCodec_v3.normalized(encoded,reference)), ...
                        'ScientificCopy:SelfReference','Equivalent scalar-index paths identify the same value.');
                    a=ScientificExactCopyCodec_v3.get(encoded,target);
                    b=ScientificExactCopyCodec_v3.get(encoded,reference);
                    if isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b))
                        parent=ScientificExactCopyCodec_v3.get(encoded,target(1:end-1));
                        assert(isstruct(parent)&&isscalar(parent)&&ischar(target{end}), ...
                            'ScientificCopy:Target','Only a scalar-struct field can be replaced.');
                        digest=C1ScientificDigest_v3(a);
                        marker=struct('exact_reference_kind','scientific-ordered-path-copy-v1', ...
                            'reference_path',{reference},'original_class',class(a), ...
                            'original_shape',size(a),'original_digest',digest);
                        encoded=ScientificExactCopyCodec_v3.put(encoded,target,marker);
                        operations{end+1,1}=struct('target_path',{target}, ...
                            'reference_path',{reference},'parent_field_order',{fieldnames(parent)}, ...
                            'original_class',class(a),'original_shape',size(a), ...
                            'original_digest',digest,'complete_value_isequaln_and_C1_equal',true);
                        row.exact_copy_replaced=true;
                    end
                end
                outcomes{k}=row;
            end
            ledger=struct('schema','scientific-ordered-exact-path-copy-ledger-v1', ...
                'original_whole_digest',originalDigest,'operations',{operations}, ...
                'pair_outcomes',{outcomes},'omitted_scientific_values',0);
        end
        function original=expand(encoded,ledger,context)
            if nargin<3,context=[];end
            assert(strcmp(ledger.schema,'scientific-ordered-exact-path-copy-ledger-v1'));
            original=encoded;
            for k=numel(ledger.operations):-1:1
                ScientificExactCopyCodec_v3.check(context);row=ledger.operations{k};
                ScientificExactCopyCodec_v3.path(row.target_path);ScientificExactCopyCodec_v3.path(row.reference_path);
                marker=ScientificExactCopyCodec_v3.get(original,row.target_path);
                assert(isstruct(marker)&&isscalar(marker)&& ...
                    isequal(sort(fieldnames(marker)),sort({'exact_reference_kind';'reference_path'; ...
                    'original_class';'original_shape';'original_digest'}))&& ...
                    strcmp(marker.exact_reference_kind,'scientific-ordered-path-copy-v1')&& ...
                    isequal(marker.reference_path,row.reference_path)&& ...
                    strcmp(marker.original_class,row.original_class)&& ...
                    isequal(marker.original_shape,row.original_shape)&& ...
                    strcmp(marker.original_digest,row.original_digest), ...
                    'ScientificCopy:Marker','The exact copy marker or ledger changed.');
                value=ScientificExactCopyCodec_v3.get(original,row.reference_path);
                assert(strcmp(class(value),row.original_class)&& ...
                    isequal(size(value),row.original_shape)&& ...
                    strcmp(C1ScientificDigest_v3(value),row.original_digest), ...
                    'ScientificCopy:Reference','The complete canonical value was not restored.');
                original=ScientificExactCopyCodec_v3.put(original,row.target_path,value);
                parent=ScientificExactCopyCodec_v3.get(original,row.target_path(1:end-1));
                parent=orderfields(parent,row.parent_field_order);
                original=ScientificExactCopyCodec_v3.put(original,row.target_path(1:end-1),parent);
            end
            assert(strcmp(C1ScientificDigest_v3(original),ledger.original_whole_digest), ...
                'ScientificCopy:WholeValue','The whole original selected value was not restored.');
        end
    end
    methods (Static,Access=private)
        function path(value)
            assert(iscell(value)&&isrow(value)&&~isempty(value));
            for k=1:numel(value)
                part=value{k};assert((ischar(part)&&isrow(part)&&~isempty(part))|| ...
                    (isnumeric(part)&&isreal(part)&&isscalar(part)&&isfinite(part)&&part>=1&&part==fix(part)), ...
                    'ScientificCopy:Path','A path contains an unsupported component.');
            end
        end
        function yes=exists(value,path)
            yes=true;
            for k=1:numel(path)
                part=path{k};
                if ischar(part)
                    if ~(isstruct(value)&&isscalar(value)&&isfield(value,part)),yes=false;return,end
                    value=value.(part);
                elseif iscell(value)
                    if part>numel(value),yes=false;return,end;value=value{part};
                elseif isstruct(value)
                    if part>numel(value),yes=false;return,end;value=value(part);
                else,yes=false;return
                end
            end
        end
        function value=get(value,path)
            for k=1:numel(path)
                part=path{k};if ischar(part),value=value.(part);elseif iscell(value),value=value{part};else,value=value(part);end
            end
        end
        function out=normalized(value,path)
            out={};
            for k=1:numel(path)
                part=path{k};
                if ischar(part),out{end+1}=part;value=value.(part);
                elseif iscell(value),out{end+1}=double(part);value=value{part};
                else
                    if ~(isscalar(value)&&part==1),out{end+1}=double(part);end
                    value=value(part);
                end
            end
        end
        function value=put(value,path,replacement)
            if isempty(path),value=replacement;return,end
            part=path{1};if ischar(part),value.(part)=ScientificExactCopyCodec_v3.put(value.(part),path(2:end),replacement); ...
            elseif iscell(value),value{part}=ScientificExactCopyCodec_v3.put(value{part},path(2:end),replacement); ...
            else,value(part)=ScientificExactCopyCodec_v3.put(value(part),path(2:end),replacement);end
        end
        function check(context),if ~isempty(context),context.check();end,end
    end
end
