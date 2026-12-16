using UnityEngine;
using System.Collections.Generic;
namespace Boltivox {
 public sealed class PlatePhysics:MonoBehaviour {
  readonly Dictionary<string,HingeJoint2D> joints=new Dictionary<string,HingeJoint2D>();
  public void Attach(string id,Vector2 anchor){var j=gameObject.AddComponent<HingeJoint2D>();j.autoConfigureConnectedAnchor=false;j.anchor=transform.InverseTransformPoint(anchor);j.connectedAnchor=anchor;j.enableCollision=false;joints.Add(id,j);}
  public void Release(string id){if(!joints.TryGetValue(id,out var j))return;j.enabled=false;Destroy(j);joints.Remove(id);}
 }
}