import assert from 'node:assert/strict'
import {calculate} from '../public/math.mjs'
for(const [i,args,expected] of [[0,[3,6,4,0],22],[0,[2,12,2,5],31],[1,[7,2,9,0],0],[2,[115,30,10,4],79],[3,[1000,4,75],700],[4,[2,4,1,7,3],66],[5,[500,60],8],[6,[12,0,8],20],[7,[30,8],22]])assert.equal(calculate(i,args.map(String)).total,expected)
for(const [i,args] of [[0,[1,6,0,6]],[0,['','1','0','0']],[1,[4,0,8,1]],[2,[10,1,2,3]],[3,[5,2,3]],[4,[1000000,1000000,0,1000000,0]],[5,[2,0]],[6,['1.5',0,0]],[7,[1,2]]])assert.throws(()=>calculate(i,args.map(String)))
console.log('18 checks passed')
